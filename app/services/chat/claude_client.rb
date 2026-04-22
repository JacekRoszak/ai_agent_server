# Wrapper na Anthropic API — centralny punkt komunikacji z Claude.
# Obsługuje streaming odpowiedzi i tool use.
#
# Użycie:
#   Chat::ClaudeClient.new(conversation).stream do |event|
#     # event to hash z typem i danymi
#   end
module Chat
  class ClaudeClient
    # Model Claude — Sonnet, tańszy i szybszy, dobry do 90% zapytań
    MODEL = "claude-sonnet-4-20250514"
    MAX_TOKENS = 8192

    def initialize(conversation)
      @conversation = conversation
      @client = Anthropic::Client.new(api_key: ENV.fetch("ANTHROPIC_API_KEY"))
    end

    # Streaming odpowiedzi — blok otrzymuje eventy w real-time
    # Typy eventów:
    #   { type: :text, data: "fragment tekstu" }
    #   { type: :tool_use, id: "...", name: "check_stock", input: { sku: "..." } }
    #   { type: :done, usage: { input_tokens: N, output_tokens: N } }
    #   { type: :error, message: "..." }
    def stream(&block)
      messages = build_messages
      tools = Tools::Registry.definitions

      params = {
        model: MODEL,
        max_tokens: MAX_TOKENS,
        system: system_prompt,
        messages: messages,
        stream: true
      }
      params[:tools] = tools if tools.any?

      full_text = ""
      tool_use_blocks = []
      input_tokens = 0
      output_tokens = 0

      @client.messages.create(**params) do |event|
        case event.type
        when "content_block_delta"
          if event.delta.type == "text_delta"
            full_text += event.delta.text
            block.call({ type: :text, data: event.delta.text })
          elsif event.delta.type == "input_json_delta"
            # Budowanie JSON input dla tool use — akumulujemy
          end
        when "content_block_start"
          if event.content_block.type == "tool_use"
            tool_use_blocks << {
              id: event.content_block.id,
              name: event.content_block.name,
              input: ""
            }
          end
        when "content_block_stop"
          if tool_use_blocks.any? && tool_use_blocks.last[:input].is_a?(String)
            # Tool use block zakończony — parsujemy input
            current_tool = tool_use_blocks.last
            begin
              current_tool[:input] = JSON.parse(current_tool[:input]) if current_tool[:input].present?
            rescue JSON::ParserError
              current_tool[:input] = {}
            end
            block.call({
              type: :tool_use,
              id: current_tool[:id],
              name: current_tool[:name],
              input: current_tool[:input]
            })
          end
        when "message_delta"
          # Końcowe statystyki użycia tokenów
          if event.usage
            output_tokens = event.usage.output_tokens
          end
        when "message_start"
          input_tokens = event.message.usage.input_tokens if event.message&.usage
        end
      end

      block.call({
        type: :done,
        full_text: full_text,
        tool_use_blocks: tool_use_blocks,
        usage: { input_tokens: input_tokens, output_tokens: output_tokens }
      })

    rescue Anthropic::Error => e
      ErrorNotifier.notify(e, context: {
        action: "claude_api_stream",
        conversation_id: @conversation.id,
        model: MODEL
      })
      block.call({ type: :error, message: "Błąd komunikacji z Claude API: #{e.message}" })
    rescue StandardError => e
      ErrorNotifier.notify(e, context: {
        action: "claude_api_stream",
        conversation_id: @conversation.id
      })
      block.call({ type: :error, message: "Wystąpił nieoczekiwany błąd." })
    end

    private

    # Budowanie listy wiadomości dla Claude API z historii konwersacji
    def build_messages
      @conversation.messages.chronological.map do |msg|
        case msg.role
        when "user"
          build_user_message(msg)
        when "assistant"
          { role: "assistant", content: msg.content }
        when "tool_call"
          # Tool use z metadanych
          tool_data = msg.metadata || {}
          {
            role: "assistant",
            content: [{
              type: "tool_use",
              id: tool_data["tool_use_id"],
              name: tool_data["tool_name"],
              input: tool_data["tool_input"] || {}
            }]
          }
        when "tool_result"
          {
            role: "user",
            content: [{
              type: "tool_result",
              tool_use_id: msg.metadata&.dig("tool_use_id"),
              content: msg.content
            }]
          }
        end
      end.compact
    end

    # Wiadomość usera — może zawierać tekst + obrazy + tekst z dokumentów
    def build_user_message(msg)
      content_parts = []

      # Tekst z załączonych dokumentów (PDF, DOCX, XLSX)
      msg.attachments.each do |att|
        if att.image?
          # Obrazy wysyłamy jako base64 do Claude vision
          image_data = File.read(att.file_path)
          content_parts << {
            type: "image",
            source: {
              type: "base64",
              media_type: att.content_type,
              data: Base64.strict_encode64(image_data)
            }
          }
        elsif att.extracted_text.present?
          content_parts << {
            type: "text",
            text: "[Załącznik: #{att.file_name}]\n#{att.extracted_text}"
          }
        end
      end

      # Tekst wiadomości
      content_parts << { type: "text", text: msg.content } if msg.content.present?

      { role: "user", content: content_parts }
    end

    # System prompt — kim jest Claude w portalu Intermeble
    def system_prompt
      prompt = <<~PROMPT
        Jesteś asystentem AI firmy Intermeble Sp. z o.o., producenta mebli.
        Odpowiadasz zawsze po polsku, w tonie neutralnym i bezpośrednim.

        Masz dostęp do narzędzi które pozwalają Ci:
        - Przeszukiwać bazę wiedzy firmy (pliki Markdown z procedurami i logiką biznesową)
        - Sprawdzać status produkcji wyrobów (zamówienia produkcyjne / production orders)
        - Sprawdzać stany magazynowe (po SKU = index + konfiguracja)

        Gdy pracownik zadaje pytanie które może wymagać informacji z bazy wiedzy
        lub danych z systemów firmy — użyj odpowiednich narzędzi zanim odpowiesz.
        Nie zgaduj — sprawdź.

        Formatuj odpowiedzi używając Markdown (nagłówki, listy, tabele, bloki kodu)
        gdy to pomaga w czytelności.
      PROMPT

      # Dołącz CLAUDE.md z bazy wiedzy jeśli istnieje
      claude_md_path = Rails.root.join("knowledge_base", "CLAUDE.md")
      if File.exist?(claude_md_path)
        prompt += "\n\n--- BAZA WIEDZY - INSTRUKCJE ---\n"
        prompt += File.read(claude_md_path)
      end

      prompt
    end
  end
end
