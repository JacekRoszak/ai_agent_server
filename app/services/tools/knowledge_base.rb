# Narzędzie do przeszukiwania bazy wiedzy firmy (pliki Markdown).
# Claude dostaje listę plików i ich opisy, sam decyduje które przeczytać.
#
# Dwa narzędzia w jednej klasie:
# - list_knowledge_files: lista plików z opisami
# - read_knowledge_file: odczyt konkretnego pliku
module Tools
  class ListKnowledgeFiles < BaseTool
    def self.tool_name = "list_knowledge_files"

    def self.description
      "Zwraca listę dostępnych plików z bazy wiedzy firmy Intermeble. " \
      "Każdy plik zawiera procedury, instrukcje lub logikę biznesową. " \
      "Użyj tego narzędzia aby sprawdzić jakie informacje są dostępne, " \
      "a następnie użyj read_knowledge_file aby przeczytać konkretny plik."
    end

    def execute(_params)
      knowledge_dir = Rails.root.join("knowledge_base")
      return "Baza wiedzy jest pusta." unless Dir.exist?(knowledge_dir)

      files = Dir.glob(File.join(knowledge_dir, "**", "*.md"))
      return "Baza wiedzy jest pusta." if files.empty?

      listing = files.map do |path|
        relative = path.sub("#{knowledge_dir}/", "")
        first_line = File.readlines(path).first&.strip&.sub(/^#+\s*/, "") || "(brak tytułu)"
        "- #{relative}: #{first_line}"
      end

      "Dostępne pliki w bazie wiedzy:\n#{listing.join("\n")}"
    end
  end

  class ReadKnowledgeFile < BaseTool
    def self.tool_name = "read_knowledge_file"

    def self.description
      "Czyta zawartość pliku z bazy wiedzy firmy Intermeble. " \
      "Podaj ścieżkę pliku (np. 'procedury/reklamacje.md') otrzymaną z list_knowledge_files."
    end

    def self.parameters
      {
        type: "object",
        properties: {
          file_path: {
            type: "string",
            description: "Ścieżka do pliku w bazie wiedzy (np. 'procedury/reklamacje.md')"
          }
        },
        required: ["file_path"]
      }
    end

    def execute(params)
      file_path = params["file_path"]
      full_path = Rails.root.join("knowledge_base", file_path)

      # Zabezpieczenie przed path traversal (np. ../../etc/passwd)
      unless full_path.to_s.start_with?(Rails.root.join("knowledge_base").to_s)
        return "Błąd: nieprawidłowa ścieżka pliku."
      end

      unless File.exist?(full_path)
        return "Plik '#{file_path}' nie istnieje w bazie wiedzy."
      end

      content = File.read(full_path)
      "Zawartość pliku '#{file_path}':\n\n#{content}"
    end
  end
end

# Rejestracja narzędzi
Tools::Registry.register(Tools::ListKnowledgeFiles)
Tools::Registry.register(Tools::ReadKnowledgeFile)
