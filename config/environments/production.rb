require "active_support/core_ext/integer/time"

Rails.application.configure do
  config.enable_reloading = false
  config.eager_load = true
  config.consider_all_requests_local = false
  config.action_controller.perform_caching = true
  config.public_file_server.headers = { "cache-control" => "public, max-age=#{1.year.to_i}" }

  # Logi
  config.log_tags = [ :request_id ]
  config.logger   = ActiveSupport::TaggedLogging.logger(STDOUT)
  config.log_level = ENV.fetch("RAILS_LOG_LEVEL", "info")
  config.silence_healthcheck_path = "/up"
  config.active_support.report_deprecations = false

  # Cache
  config.cache_store = :solid_cache_store

  # Background jobs — Sidekiq zamiast Solid Queue
  config.active_job.queue_adapter = :sidekiq

  # ActionCable — Redis
  # config.action_cable.url = "wss://ai-agent.intermeble.local/cable"
  # config.action_cable.allowed_request_origins = [/http:\/\/192\.168\..*/]

  # === ActionMailer — SMTP Intermeble (identycznie jak helpdesk/aviso) ===
  config.action_mailer.delivery_method = :smtp
  config.action_mailer.perform_deliveries = true
  config.action_mailer.raise_delivery_errors = false
  config.action_mailer.default_url_options = { host: ENV.fetch("MAILER_HOST", "ai-agent.intermeble.local") }
  config.action_mailer.smtp_settings = {
    user_name: ENV["EMAIL_ADDRESS"],
    password: ENV["EMAIL_PASSWORD"],
    address: "intermeble.home.pl",
    port: 465,
    authentication: :plain,
    enable_starttls_auto: true,
    tls: true
  }

  config.i18n.fallbacks = true
  config.active_record.dump_schema_after_migration = false
  config.active_record.attributes_for_inspect = [ :id ]
end
