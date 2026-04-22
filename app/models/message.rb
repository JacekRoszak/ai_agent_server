# Wiadomość w konwersacji.
# role: "user" (od pracownika), "assistant" (od Claude),
#        "tool_call" (Claude wywołuje narzędzie), "tool_result" (wynik narzędzia)
# metadata: JSONB — dodatkowe dane (np. info o tool use, załącznikach)
class Message < ApplicationRecord
  belongs_to :conversation
  has_many :attachments, dependent: :destroy
  has_many :tool_executions, dependent: :destroy

  validates :role, presence: true, inclusion: {
    in: %w[user assistant system tool_call tool_result]
  }

  scope :chronological, -> { order(created_at: :asc) }

  # Aktualizacja updated_at konwersacji po dodaniu wiadomości
  # (żeby sortowanie recent conversations działało poprawnie)
  after_create :touch_conversation

  private

  def touch_conversation
    conversation.touch
  end
end
