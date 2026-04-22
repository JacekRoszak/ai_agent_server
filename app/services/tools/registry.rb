# Rejestr narzędzi Claude — centralne miejsce rejestracji i dostępu.
# Nowe narzędzie dodajemy przez: Tools::Registry.register(Tools::CheckStock)
# Claude API dostaje definicje wszystkich zarejestrowanych narzędzi.
#
# Wykonanie narzędzia po nazwie:
#   Tools::Registry.execute("check_stock", params, message: msg)
module Tools
  class Registry
    @tools = {}

    class << self
      # Rejestracja narzędzia
      def register(tool_class)
        @tools[tool_class.tool_name] = tool_class
      end

      # Definicje wszystkich narzędzi w formacie Claude API
      def definitions
        @tools.values.map(&:definition)
      end

      # Znalezienie klasy narzędzia po nazwie
      def find(tool_name)
        @tools[tool_name]
      end

      # Wykonanie narzędzia po nazwie z bezpiecznym logowaniem
      def execute(tool_name, params, message:)
        tool_class = find(tool_name)
        unless tool_class
          return "Nieznane narzędzie: #{tool_name}"
        end

        tool_class.new.safe_execute(params, message: message)
      end

      # Lista zarejestrowanych narzędzi (do debugowania)
      def registered
        @tools.keys
      end
    end
  end
end
