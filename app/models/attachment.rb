# Załącznik do wiadomości — plik uploadowany przez użytkownika.
# extracted_text: tekst wyciągnięty z PDF/DOCX/XLSX — wysyłany do Claude jako kontekst.
# Pliki przechowywane na dysku serwera (file_path), nie w bazie.
class Attachment < ApplicationRecord
  belongs_to :message

  validates :file_name, presence: true
  validates :content_type, presence: true

  # Czy plik jest obrazem (do wysłania do Claude jako vision)
  def image?
    content_type&.start_with?("image/")
  end

  # Czy plik jest dokumentem z którego można wyciągnąć tekst
  def document?
    %w[application/pdf
       application/vnd.openxmlformats-officedocument.wordprocessingml.document
       application/vnd.openxmlformats-officedocument.spreadsheetml.sheet].include?(content_type)
  end
end
