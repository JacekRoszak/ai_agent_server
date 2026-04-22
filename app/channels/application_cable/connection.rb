# Połączenie ActionCable — identyfikacja usera przez sesję Rails.
# WebSocket musi znać current_user żeby ChatChannel mógł weryfikować dostęp.
module ApplicationCable
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      self.current_user = find_verified_user
    end

    private

    def find_verified_user
      # Odczytanie user_id z sesji Rails (cookie)
      if (user_id = request.session[:user_id])
        User.find_by(id: user_id)
      else
        reject_unauthorized_connection
      end
    end
  end
end
