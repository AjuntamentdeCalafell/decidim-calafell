# frozen_string_literal: true

# Project specific Decidim configuration.
#
# Decidim 0.31 reads its settings from ENV when the gem is required, before
# Figjam has loaded config/application.yml. The settings this project relies on
# are therefore set explicitly here (they used to come from config/secrets.yml).
require Rails.root.join("app/services/parlem_sms_gateway")

Decidim.configure do |config|
  config.application_name = Decidim::Env.new("DECIDIM_APPLICATION_NAME", "Decidim Calafell").to_s
  config.mailer_sender = Decidim::Env.new("DECIDIM_MAILER_SENDER", "pciutadana@calafell.org").to_s

  config.available_locales = %w(ca es)
  config.default_locale = Decidim::Env.new("DECIDIM_DEFAULT_LOCALE", "ca").to_s

  config.enable_html_header_snippets = Decidim::Env.new("DECIDIM_ENABLE_HTML_HEADER_SNIPPETS").present?

  track_newsletter_links = Decidim::Env.new("DECIDIM_TRACK_NEWSLETTER_LINKS", "auto").default_or_present_if_exists
  config.track_newsletter_links = track_newsletter_links unless track_newsletter_links == "auto"

  # Max requests in a time period to prevent DoS attacks. Only applied on production.
  config.throttling_max_requests = Decidim::Env.new("DECIDIM_THROTTLING_MAX_REQUESTS", "100").to_i
  config.throttling_period = Decidim::Env.new("DECIDIM_THROTTLING_PERIOD", "1").to_i.minutes

  config.follow_http_x_forwarded_host = Decidim::Env.new("DECIDIM_FOLLOW_HTTP_X_FORWARDED_HOST").present?

  # Providers are enabled even without credentials in ENV, as each organization
  # can set its own from the system panel.
  config.omniauth_providers[:facebook].merge!(
    enabled: !Rails.env.development?,
    app_id: ENV.fetch("OMNIAUTH_FACEBOOK_APP_ID", nil),
    app_secret: ENV.fetch("OMNIAUTH_FACEBOOK_APP_SECRET", nil)
  )
  config.omniauth_providers[:twitter].merge!(
    enabled: Rails.env.test?,
    api_key: ENV.fetch("OMNIAUTH_TWITTER_API_KEY", nil),
    api_secret: ENV.fetch("OMNIAUTH_TWITTER_API_SECRET", nil)
  )
  config.omniauth_providers[:google_oauth2].merge!( # rubocop:disable Naming/VariableNumber
    enabled: !Rails.env.development?,
    client_id: ENV.fetch("OMNIAUTH_GOOGLE_CLIENT_ID", nil),
    client_secret: ENV.fetch("OMNIAUTH_GOOGLE_CLIENT_SECRET", nil)
  )
  # Registered by decidim-idcat_mobil, which already reads its credentials from ENV.
  config.omniauth_providers[:idcat_mobil][:enabled] = !Rails.env.local?

  config.maps = {
    provider: :here,
    api_key: ENV.fetch("HERE_API_KEY", nil),
    static: { url: "https://image.maps.hereapi.com/mia/v3/base/mc/overlay" }
  }
  config.geocoder = {
    timeout: 5,
    units: :km
  }

  config.sms_gateway_service = "ParlemSmsGateway"

  # CSP keywords such as 'self' must keep their quotes.
  # rubocop:disable Lint/PercentStringArray
  config.content_security_policies_extra = {
    "img-src" => %w('self' data: https://*.s3.eu-west-3.amazonaws.com),
    "connect-src" => %w('self' https://*.s3.eu-west-3.amazonaws.com),
    "media-src" => %w('self' https://*.s3.eu-west-3.amazonaws.com),
    "frame-src" => %w('self' https://rootsys.dev/.zetta/calafell-peça-a-peça.html),
    "default-src" => %w('self' https://rootsys.dev/.zetta/calafell-peça-a-peça.html 'unsafe-inline')
  }
  # rubocop:enable Lint/PercentStringArray
end

if Decidim.module_installed? :verifications
  Decidim::Verifications.configure do |config|
    config.document_types = Decidim::Env.new("VERIFICATIONS_DOCUMENT_TYPES", "identification_number,passport").to_array
  end
end

Rails.application.config.i18n.available_locales = Decidim.available_locales
Rails.application.config.i18n.default_locale = Decidim.default_locale

Decidim.register_assets_path File.expand_path("app/packs", Rails.application.root)
