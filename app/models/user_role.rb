# Rola użytkownika w portalu AI.
# Role są synchronizowane z helpdesk przy każdym logowaniu.
# Prefix ai_server: — np. ai_server:user, ai_server:admin, ai_server:erp_access
class UserRole < ApplicationRecord
  belongs_to :user

  validates :role_name, presence: true
  validates :role_name, uniqueness: { scope: :user_id }
end
