source "https://rubygems.org"

gem "rails", "~> 8.1.3"
gem "propshaft"
gem "pg", "~> 1.1"
gem "puma", ">= 5.0"
gem "importmap-rails"
gem "turbo-rails"
gem "stimulus-rails"
gem "cssbundling-rails"
gem "jbuilder"

# Windows timezone data
gem "tzinfo-data", platforms: %i[ windows jruby ]

# Rails 8 solid adapters
gem "solid_cache"
gem "solid_queue"
gem "solid_cable"

# Boot performance
gem "bootsnap", require: false

# Widoki Slim
gem "slim-rails"

# Claude API — oficjalny SDK Anthropic
gem "anthropic"

# Background jobs
gem "sidekiq"
gem "sidekiq-cron"

# Ekstrakcja tekstu z uploadowanych plików
gem "pdf-reader"     # PDF
gem "docx"           # Word DOCX
gem "roo"            # Excel XLSX/CSV

# HTTP client — requesty do helpdesk API, communication_middleware
gem "httparty"

group :development, :test do
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"
  gem "bundler-audit", require: false
  gem "brakeman", require: false
  gem "rubocop-rails-omakase", require: false

  # Testy
  gem "rspec-rails"
  gem "factory_bot_rails"
  gem "faker"
end

group :development do
  gem "web-console"
end

group :test do
  gem "shoulda-matchers"
  gem "webmock"
end
