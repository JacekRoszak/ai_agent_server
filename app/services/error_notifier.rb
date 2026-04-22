# Centralny serwis obsługi błędów — wysyła opisane maile na grupę błędów.
# Używany w begin/rescue w całej aplikacji zamiast rozrzuconych rescue bloków.
#
# Użycie:
#   ErrorNotifier.notify(error, context: { user_id: 1, action: "check_stock" })
#
# Mail trafia na: grupa_bledy_webaplikacji@intermeble.com.pl
# Z adresu: ai_agent_serwer@intermeble.com.pl
class ErrorNotifier
  # Główna metoda — loguje błąd i wysyła maila w tle (Sidekiq)
  def self.notify(error, context: {})
    # Log do Rails logger
    Rails.logger.error("[ErrorNotifier] #{error.class}: #{error.message}")
    Rails.logger.error(error.backtrace&.first(20)&.join("\n"))

    # Wysyłka maila w tle — żeby nie blokować głównego procesu
    ErrorMailer.error_notification(
      error_class: error.class.name,
      error_message: error.message,
      backtrace: error.backtrace&.first(30)&.join("\n"),
      context: context,
      timestamp: Time.current
    ).deliver_later
  rescue StandardError => mail_error
    # Jeśli nawet wysyłka maila się nie uda — logujemy, nie rzucamy dalej
    Rails.logger.error("[ErrorNotifier] Nie udało się wysłać maila z błędem: #{mail_error.message}")
  end
end
