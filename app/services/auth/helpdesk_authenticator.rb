# Serwis autentykacji przez API helpdesk (intermeble_help).
# Wysyła email + hasło do helpdesk, sprawdza odpowiedź.
# Po pozytywnej odpowiedzi — tworzy lub aktualizuje usera lokalnie
# i synchronizuje role ai_server:*.
#
# Użycie:
#   result = Auth::HelpdeskAuthenticator.new(email, password).authenticate
#   result.success?  # => true/false
#   result.user      # => User (lokalny)
#   result.error     # => String (komunikat błędu)
module Auth
  class HelpdeskAuthenticator
    # URL endpointu w helpdesku — POST /api/v1/ai_agent/authenticate
    HELPDESK_AUTH_URL = ENV.fetch("HELPDESK_AUTH_URL", "http://192.168.61.28:3000/api/v1/ai_agent/authenticate")

    Result = Struct.new(:success?, :user, :error, keyword_init: true)

    def initialize(email, password)
      @email = email
      @password = password
    end

    def authenticate
      response = call_helpdesk_api

      unless response.success?
        error_msg = parse_error(response)
        return Result.new(success?: false, error: error_msg)
      end

      data = response.parsed_response["user"]
      user = find_or_create_user(data)
      user.sync_roles!(data["roles"])
      user.update!(last_login_at: Time.current)

      Result.new(success?: true, user: user)

    rescue HTTParty::Error, Errno::ECONNREFUSED, Errno::ETIMEDOUT, SocketError => e
      # Błąd połączenia z helpdeskiem — serwer niedostępny, timeout itd.
      ErrorNotifier.notify(e, context: { action: "helpdesk_auth", email: @email })
      Result.new(success?: false, error: "Nie można połączyć się z serwerem autentykacji. Spróbuj ponownie później.")
    rescue StandardError => e
      ErrorNotifier.notify(e, context: { action: "helpdesk_auth", email: @email })
      Result.new(success?: false, error: "Wystąpił nieoczekiwany błąd podczas logowania.")
    end

    private

    def call_helpdesk_api
      HTTParty.post(
        HELPDESK_AUTH_URL,
        body: { email: @email, password: @password }.to_json,
        headers: { "Content-Type" => "application/json" },
        timeout: 10
      )
    end

    def parse_error(response)
      response.parsed_response&.dig("error") || "Nieprawidłowe dane logowania"
    rescue StandardError
      "Nieprawidłowe dane logowania"
    end

    # Tworzymy lokalnego usera jako cache — nie trzymamy haseł
    def find_or_create_user(data)
      User.find_or_initialize_by(email: data["email"]).tap do |user|
        user.full_name = data["full_name"]
        user.helpdesk_user_id = data["id"]
        user.active = true
        user.save!
      end
    end
  end
end
