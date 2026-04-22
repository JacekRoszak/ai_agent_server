# Job uruchamiany po wysłaniu wiadomości przez usera.
# Wywołuje Claude API ze streamingiem i broadcastuje tokeny przez ActionCable.
# Obsługuje tool use — gdy Claude chce użyć narzędzia, wykonuje je i kontynuuje.
class ChatResponseJob < ApplicationJob
  queue_as :chat

  # Maksymalna liczba iteracji tool use w jednym zapytaniu
  # (zabezpieczenie przed nieskończoną pętlą)
  MAX_TOOL_ITERATIONS = 10

  def perform(conversation_id)
    conversation = Conversation.find(conversation_id)
    channel = "chat_#{conversation.id}"

    iteration = 0

    loop do
      iteration += 1
      if iteration > MAX_TOOL_ITERATIONS
        broadcast(channel, type: "error", data: "Przekroczono limit wywołań narzędzi.")
        break
      end

      has_tool_use = false
      full_text = ""
      tool_use_blocks = []

      # Streaming odpowiedzi Claude
      Chat::ClaudeClient.new(conversation).stream do |event|
        case event[:type]
        when :text
          full_text += event[:data]
          broadcast(channel, type: "text", data: event[:data])

        when :tool_use
          has_tool_use = true
          tool_use_blocks << event
          broadcast(channel, type: "tool_use", data: {
            name: event[:name],
            input: event[:input]
          })

        when :done
          # Zapisz odpowiedź tekstową Claude (jeśli jest)
          if full_text.present?
            conversation.messages.create!(
              role: "assistant",
              content: full_text,
              token_count: event.dig(:usage, :output_tokens)
            )
          end

        when :error
          broadcast(channel, type: "error", data: event[:message])
          return # Przerywamy przy błędzie
        end
      end

      # Jeśli Claude użył narzędzi — wykonujemy je i kontynuujemy
      if has_tool_use && tool_use_blocks.any?
        tool_use_blocks.each do |tool_event|
          # Zapisz tool_call jako wiadomość
          tool_call_msg = conversation.messages.create!(
            role: "tool_call",
            content: "Wywołanie narzędzia: #{tool_event[:name]}",
            metadata: {
              tool_use_id: tool_event[:id],
              tool_name: tool_event[:name],
              tool_input: tool_event[:input]
            }
          )

          # Wykonaj narzędzie
          result = Tools::Registry.execute(
            tool_event[:name],
            tool_event[:input],
            message: tool_call_msg
          )

          # Zapisz wynik jako wiadomość tool_result
          conversation.messages.create!(
            role: "tool_result",
            content: result,
            metadata: { tool_use_id: tool_event[:id] }
          )
        end

        # Kontynuuj pętlę — Claude dostanie wyniki narzędzi i odpowie
        next
      end

      # Brak tool use — koniec pętli
      break
    end

    # Wygeneruj tytuł konwersacji jeśli to pierwsza odpowiedź
    generate_title(conversation) if conversation.messages.count <= 3

    broadcast(channel, type: "done")

  rescue StandardError => e
    ErrorNotifier.notify(e, context: {
      action: "chat_response_job",
      conversation_id: conversation_id
    })
    broadcast("chat_#{conversation_id}", type: "error",
      data: "Wystąpił błąd podczas generowania odpowiedzi.")
  end

  private

  def broadcast(channel, data)
    ActionCable.server.broadcast(channel, data)
  end

  # Automatyczne generowanie tytułu konwersacji na podstawie pierwszej wiadomości
  def generate_title(conversation)
    first_message = conversation.messages.where(role: "user").first
    return unless first_message

    # Tytuł = skrócona pierwsza wiadomość (max 60 znaków)
    title = first_message.content.truncate(60)
    conversation.update!(title: title)
    broadcast("chat_#{conversation.id}", type: "title_update", data: title)
  end
end
