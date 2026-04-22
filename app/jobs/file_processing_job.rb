# Job do ekstrakcji tekstu z uploadowanych plików (PDF, DOCX, XLSX).
# Wyciągnięty tekst zapisujemy w attachment.extracted_text
# żeby Claude mógł go przeczytać jako kontekst.
class FileProcessingJob < ApplicationJob
  queue_as :default

  def perform(attachment_id)
    attachment = Attachment.find(attachment_id)
    return if attachment.extracted_text.present? # Już przetworzone

    text = case attachment.content_type
    when "application/pdf"
      extract_pdf(attachment.file_path)
    when "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
      extract_docx(attachment.file_path)
    when "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
      extract_xlsx(attachment.file_path)
    else
      "Nieobsługiwany format pliku: #{attachment.content_type}"
    end

    attachment.update!(extracted_text: text)

  rescue StandardError => e
    ErrorNotifier.notify(e, context: {
      action: "file_processing",
      attachment_id: attachment_id,
      file_name: attachment.file_name,
      content_type: attachment.content_type
    })
    attachment.update!(extracted_text: "[Błąd ekstrakcji tekstu: #{e.message}]")
  end

  private

  # Ekstrakcja tekstu z PDF — gem pdf-reader
  def extract_pdf(file_path)
    reader = PDF::Reader.new(file_path)
    reader.pages.map(&:text).join("\n\n")
  end

  # Ekstrakcja tekstu z DOCX — gem docx
  def extract_docx(file_path)
    doc = Docx::Document.open(file_path)
    doc.paragraphs.map(&:text).join("\n")
  end

  # Ekstrakcja danych z XLSX — gem roo
  # Zwraca tabelę w formacie tekstowym (Markdown table)
  def extract_xlsx(file_path)
    xlsx = Roo::Spreadsheet.open(file_path)
    output = []

    xlsx.sheets.each do |sheet_name|
      sheet = xlsx.sheet(sheet_name)
      output << "## Arkusz: #{sheet_name}\n"

      rows = sheet.parse(headers: false)
      next if rows.empty?

      # Nagłówki (pierwszy wiersz)
      headers = rows.first.map(&:to_s)
      output << "| #{headers.join(' | ')} |"
      output << "| #{headers.map { '---' }.join(' | ')} |"

      # Dane
      rows[1..].each do |row|
        output << "| #{row.map(&:to_s).join(' | ')} |"
      end

      output << ""
    end

    output.join("\n")
  end
end
