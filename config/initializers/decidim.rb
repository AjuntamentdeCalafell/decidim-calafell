# frozen_string_literal: true

# Project specific Decidim configuration.
#
# Since Decidim 0.31 the generic settings (application name, mailer sender,
# locales, throttling, omniauth providers...) are read from ENV by Decidim
# itself (see config/application.yml), so only what is specific to this
# project is configured here.
require Rails.root.join("app/services/parlem_sms_gateway")

Decidim.configure do |config|
  config.available_locales = %w(ca es)
  config.default_locale = Decidim::Env.new("DECIDIM_DEFAULT_LOCALE", "ca").to_s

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
