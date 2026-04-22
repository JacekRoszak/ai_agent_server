# Sesja trwa 7 dni — sieć lokalna, niskie ryzyko bezpieczeństwa.
# Cookie-based session — proste, bezstanowe po stronie serwera.
Rails.application.config.session_store :cookie_store,
  key: "_ai_agent_server_session",
  expire_after: 7.days
