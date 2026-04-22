# Mailer do wysyłki powiadomień o błędach aplikacji.
# Trafia na: grupa_bledy_webaplikacji@intermeble.com.pl
# Wysyłany przez ErrorNotifier — nigdy bezpośrednio.
class ErrorMailer < ApplicationMailer
  default to: "grupa_bledy_webaplikacji@intermeble.com.pl"

  def error_notification(error_class:, error_message:, backtrace:, context:, timestamp:)
    @error_class = error_class
    @error_message = error_message
    @backtrace = backtrace
    @context = context
    @timestamp = timestamp

    mail(
      subject: "[ai_agent_server] #{error_class}: #{error_message.truncate(80)}"
    )
  end
end
