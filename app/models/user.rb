# Model użytkownika portalu AI.
# Nie przechowujemy haseł — autentykacja przez API helpdesk (intermeble_help).
# Dane usera są cache'owane lokalnie po zalogowaniu.
# Role z prefixem ai_server: decydują o uprawnieniach w portalu.
class User < ApplicationRecord
  has_many :user_roles, dependent: :destroy
  has_many :conversations, dependent: :destroy

  validates :email, presence: true, uniqueness: true
  validates :full_name, presence: true

  scope :active, -> { where(active: true) }

  # Sprawdzenie czy user ma daną rolę (np. "ai_server:admin")
  def has_role?(role_name)
    user_roles.exists?(role_name: role_name)
  end

  # Wszystkie role ai_server:* jako tablica stringów
  def ai_roles
    user_roles.pluck(:role_name)
  end

  # Synchronizacja ról z helpdesk — nadpisuje lokalne role danymi z API
  def sync_roles!(roles_from_helpdesk)
    transaction do
      user_roles.destroy_all
      roles_from_helpdesk.each do |role_name|
        user_roles.create!(role_name: role_name, granted_at: Time.current)
      end
    end
  end
end
