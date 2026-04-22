# Konfiguracja Sidekiq — background jobs i scheduled tasks.
# Redis db 0 — Sidekiq queues, db 1 — ActionCable.
Sidekiq.configure_server do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }

  # Sidekiq-cron — scheduled tasks (zaplanowane joby cykliczne)
  schedule_file = Rails.root.join("config", "sidekiq_cron.yml")
  if File.exist?(schedule_file)
    Sidekiq::Cron::Job.load_from_hash!(YAML.load_file(schedule_file))
  end
end

Sidekiq.configure_client do |config|
  config.redis = { url: ENV.fetch("REDIS_URL", "redis://localhost:6379/0") }
end
