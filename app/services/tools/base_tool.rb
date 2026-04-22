# Klasa bazowa dla narzędzi Claude (tool use).
# Każde narzędzie dziedziczy z BaseTool i implementuje:
#   - self.tool_name — unikalna nazwa narzędzia
#   - self.description — opis dla Claude (co narzędzie robi)
#   - self.parameters — parametry w formacie JSON Schema
#   - execute(params) — logika narzędzia, zwraca string z wynikiem
#
# Przykład:
#   class Tools::CheckStock < Tools::BaseTool
#     def self.tool_name = "check_stock"
#     def self.description = "Sprawdza stan magazynowy wyrobu po SKU"
#     def self.parameters = { ... }
#     def execute(params) = "Stan: 45 szt."
#   end
module Tools
  class BaseTool
    def self.tool_name
      raise NotImplementedError
    end

    def self.description
      raise NotImplementedError
    end

    # JSON Schema parametrów — format wymagany przez Claude API
    def self.parameters
      { type: "object", properties: {}, required: [] }
    end

    # Definicja narzędzia w formacie Claude API
    def self.definition
      {
        name: tool_name,
        description: description,
        input_schema: parameters
      }
    end

    # Wykonanie narzędzia z logowaniem i obsługą błędów
    # Zwraca string z wynikiem (do odesłania Claude)
    def execute(params)
      raise NotImplementedError
    end

    # Bezpieczne wykonanie z rescue i logowaniem do ToolExecution
    def safe_execute(params, message:)
      start_time = Process.clock_gettime(Process::CLOCK_MONOTONIC)

      result = execute(params)
      duration = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - start_time) * 1000).round

      ToolExecution.create!(
        message: message,
        tool_name: self.class.tool_name,
        input_params: params,
        output: { result: result },
        duration_ms: duration,
        success: true
      )

      result
    rescue StandardError => e
      duration = ((Process.clock_gettime(Process::CLOCK_MONOTONIC) - start_time) * 1000).round

      ToolExecution.create!(
        message: message,
        tool_name: self.class.tool_name,
        input_params: params,
        output: { error: e.message },
        duration_ms: duration,
        success: false,
        error_message: e.message
      )

      ErrorNotifier.notify(e, context: {
        action: "tool_execution",
        tool: self.class.tool_name,
        params: params
      })

      "Błąd narzędzia #{self.class.tool_name}: #{e.message}"
    end
  end
end
