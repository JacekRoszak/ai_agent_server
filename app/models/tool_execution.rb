# Log wykonania narzędzia przez Claude (tool use).
# Zapisujemy każde wywołanie narzędzia — do debugowania i analizy użycia.
# input_params i output to JSONB — pełne dane wejściowe i wyjściowe.
class ToolExecution < ApplicationRecord
  belongs_to :message

  validates :tool_name, presence: true

  scope :successful, -> { where(success: true) }
  scope :failed, -> { where(success: false) }
  scope :recent, -> { order(created_at: :desc) }
end
