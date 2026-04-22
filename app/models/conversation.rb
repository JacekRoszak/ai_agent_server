# Konwersacja (wątek czatu) między użytkownikiem a Claude.
# Tytuł generowany automatycznie przez Claude po pierwszej wiadomości.
# Konwersacje są trwałe — historia chatów widoczna w sidebarze.
class Conversation < ApplicationRecord
  belongs_to :user
  has_many :messages, dependent: :destroy

  scope :recent, -> { order(updated_at: :desc) }

  # Łączna liczba tokenów w konwersacji (do ostrzeżenia o długości)
  def total_tokens
    messages.sum(:token_count)
  end

  # Czy konwersacja jest bardzo długa? Próg: 100_000 tokenów
  def long?
    total_tokens > 100_000
  end
end
