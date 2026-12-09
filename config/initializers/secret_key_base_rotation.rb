# frozen_string_literal: true

# Cookie rotations so existing sessions keep working:
#
# - SHA1 -> SHA256: since `config.load_defaults 7.0` the key generator uses SHA256
#   (`active_support.key_generator_hash_digest_class`). Cookies signed/encrypted
#   before upgrading to Rails 7.2 (load_defaults 6.0) were derived with SHA1.
# - OLD_SECRET_KEY_BASE -> SECRET_KEY_BASE: cookies created with the previous
#   secret (see the `rotate_secret` rake tasks). They were derived with SHA1 too.
#
# Once every pre-upgrade cookie has expired these rotations can be removed.
Rails.application.config.after_initialize do
  Rails.application.config.action_dispatch.cookies_rotations.tap do |cookies|
    authenticated_encrypted_cookie_salt = Rails.application.config.action_dispatch.authenticated_encrypted_cookie_salt
    signed_cookie_salt = Rails.application.config.action_dispatch.signed_cookie_salt
    key_len = ActiveSupport::MessageEncryptor.key_len

    secret_key_bases = [Rails.application.secret_key_base, ENV.fetch("OLD_SECRET_KEY_BASE", nil)].compact_blank.uniq

    secret_key_bases.each do |secret_key_base|
      key_generator = ActiveSupport::KeyGenerator.new(
        secret_key_base, iterations: 1000, hash_digest_class: OpenSSL::Digest::SHA1
      )

      cookies.rotate :encrypted, key_generator.generate_key(authenticated_encrypted_cookie_salt, key_len)
      cookies.rotate :signed, key_generator.generate_key(signed_cookie_salt)
    end
  end
end
