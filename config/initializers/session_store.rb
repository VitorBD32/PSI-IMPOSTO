Rails.application.config.session_store :cookie_store,
  key: "_psi_imposto_session",
  expire_after: 12.hours,
  same_site: :lax,
  secure: Rails.env.production? && ENV["DISABLE_SSL"] != "true",
  httponly: true
