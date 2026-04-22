# Kontroler wiadomości — obsługuje wysyłanie wiadomości do Claude.
# Po zapisaniu wiadomości usera uruchamia ChatResponseJob
# który wywołuje Claude API i streamuje odpowiedź przez ActionCable.
class MessagesController < ApplicationController
  before_action :set_conversation

  # POST /conversations/:conversation_id/messages
  def create
    # Zapisz wiadomość usera
    message = @conversation.messages.create!(
      role: "user",
      content: params[:content]
    )

    # Obsługa załączników (jeśli są)
    if params[:attachments].present?
      params[:attachments].each do |file|
        process_attachment(message, file)
      end
    end

    # Uruchom job który wywoła Claude API i streamuje odpowiedź
    ChatResponseJob.perform_later(@conversation.id)

    head :ok
  end

  private

  def set_conversation
    @conversation = current_user.conversations.find(params[:conversation_id])
  end

  # Zapisanie załącznika na dysku i ekstrakcja tekstu
  def process_attachment(message, file)
    # Ścieżka zapisu — /data/uploads/conversation_id/filename
    upload_dir = Rails.root.join("storage", "uploads", @conversation.id.to_s)
    FileUtils.mkdir_p(upload_dir)
    file_path = upload_dir.join(file.original_filename)
    File.open(file_path, "wb") { |f| f.write(file.read) }

    attachment = message.attachments.create!(
      file_name: file.original_filename,
      content_type: file.content_type,
      file_size: file.size,
      file_path: file_path.to_s
    )

    # Ekstrakcja tekstu z dokumentów w tle
    if attachment.document?
      FileProcessingJob.perform_later(attachment.id)
    end
  rescue StandardError => e
    ErrorNotifier.notify(e, context: {
      action: "process_attachment",
      conversation_id: @conversation.id,
      file_name: file.original_filename
    })
  end
end
