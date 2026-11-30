client_id = ENV["GOOGLE_CLIENT_ID"].to_s
client_secret = ENV["GOOGLE_CLIENT_SECRET"].to_s

if client_id.present? && client_secret.present?
  Rails.application.config.middleware.use OmniAuth::Builder do
    provider :google_oauth2, client_id, client_secret,
      scope: "email,profile",
      prompt: "select_account",
      access_type: "online"
  end
end

OmniAuth.config.allowed_request_methods = %i[post]
OmniAuth.config.silence_get_warning = true
