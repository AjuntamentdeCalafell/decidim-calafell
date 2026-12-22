# frozen_string_literal: true

require Rails.root.join("app/services/parlem_sms_gateway")

# Decidim 0.31 reads its settings from ENV when the gem is required, before Figjam
# loads config/application.yml, so the ones that used to come from
# config/secrets.yml are set here.
Decidim.configure do |config|
  config.application_name = Decidim::Env.new("DECIDIM_APPLICATION_NAME", "Decidim Calafell").to_s
  config.mailer_sender = Decidim::Env.new("DECIDIM_MAILER_SENDER", "pciutadana@calafell.org").to_s

  # Sets the list of available locales for the whole application.
  #
  # When an organization is created through the System area, system admins will
  # be able to choose the available languages for that organization. That list
  # of languages will be equal or a subset of the list in this file.
  # config.available_locales = Rails.application.secrets.decidim[:available_locales].presence || [:en]
  # Or block set it up manually and prevent ENV manipulation:
  config.available_locales = %w(ca es)

  # Sets the default locale for new organizations. When creating a new
  # organization from the System area, system admins will be able to overwrite
  # this value for that specific organization.
  config.default_locale = Decidim::Env.new("DECIDIM_DEFAULT_LOCALE", "ca").to_s

  # Custom HTML Header snippets
  #
  # The most common use is to integrate third-party services that require some
  # extra JavaScript or CSS. Also, you can use it to add extra meta tags to the
  # HTML. Note that this will only be rendered in public pages, not in the admin
  # section.
  #
  # Before enabling this you should ensure that any tracking that might be done
  # is in accordance with the rules and regulations that apply to your
  # environment and usage scenarios. This component also comes with the risk
  # that an organization's administrator injects malicious scripts to spy on or
  # take over user accounts.
  #
  config.enable_html_header_snippets = Decidim::Env.new("DECIDIM_ENABLE_HTML_HEADER_SNIPPETS").present?

  # Allow organizations admins to track newsletter links.
  track_newsletter_links = Decidim::Env.new("DECIDIM_TRACK_NEWSLETTER_LINKS", "auto").default_or_present_if_exists
  config.track_newsletter_links = track_newsletter_links unless track_newsletter_links == "auto"

  # Map and Geocoder configuration
  config.maps = {
    provider: :here,
    api_key: Rails.env.local? ? "fakekey" : ENV.fetch("HERE_API_KEY", nil),
    static: { url: "https://image.maps.hereapi.com/mia/v3/base/mc/overlay" }
  }

  config.geocoder = {
    timeout: 5,
    units: :km
  }

  # Workaround to enable SVG assets cors
  # Disabled explicitly, as Decidim 0.31 would enable it with DECIDIM_CORS_ENABLED.
  config.cors_enabled = false

  # Max requests in a time period to prevent DoS attacks. Only applied on production.
  config.throttling_max_requests = Decidim::Env.new("DECIDIM_THROTTLING_MAX_REQUESTS", "100").to_i

  # Time window in which the throttling is applied.
  config.throttling_period = Decidim::Env.new("DECIDIM_THROTTLING_PERIOD", "1").to_i.minutes

  config.follow_http_x_forwarded_host = Decidim::Env.new("DECIDIM_FOLLOW_HTTP_X_FORWARDED_HOST").present?

  # Custom resource reference generator method
  # config.resource_reference_generator = lambda do |resource, feature|
  #   # Implement your custom method to generate resources references
  #   "1234-#{resource.id}"
  # end

  # Currency unit
  # config.currency_unit = "€"

  # The number of reports which an object can receive before hiding it
  # config.max_reports_before_hiding = 3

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
  config.omniauth_providers[:idcat_mobil][:enabled] = !Rails.env.local? && ENV.fetch("IDCAT_MOBIL_CLIENT_ID", nil).present?

  config.sms_gateway_service = "ParlemSmsGateway"

  # rubocop: disable Lint/PercentStringArray
  config.content_security_policies_extra = {
    "img-src" => %w('self' data: https://*.s3.eu-west-3.amazonaws.com),
    "connect-src" => %w('self' https://*.s3.eu-west-3.amazonaws.com),
    "frame-src" => %w('self' https://rootsys.dev/.zetta/calafell-peça-a-peça.html),
    "default-src" => %w('self' https://rootsys.dev/.zetta/calafell-peça-a-peça.html 'unsafe-inline')
  }
  # rubocop: enable Lint/PercentStringArray

  if Decidim.module_installed? :verifications
    Decidim::Verifications.configure do |config|
      config.document_types = %w(identification_number passport)
    end
  end
end

# Inform Decidim about the assets folder
Decidim.register_assets_path File.expand_path("app/packs", Rails.application.root)

Rails.application.config.i18n.available_locales = Decidim.available_locales
Rails.application.config.i18n.default_locale = Decidim.default_locale

# Inform Decidim about the assets folder
Decidim.register_assets_path File.expand_path("app/packs", Rails.application.root)
