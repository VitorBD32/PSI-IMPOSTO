# Be sure to restart your server when you modify this file.

# Configure parameters to be partially matched (e.g. passw matches password) and filtered from the log file.
# Use this to limit dissemination of sensitive information.
# See the ActiveSupport::ParameterFilter documentation for supported notations and behaviors.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc,
  :session_token, :code, :state, :credential, :google_uid, :authorization, :message,
  :amount, :monthly_revenue, :annual_revenue, :quantity,
  :receita_saude, :carne_leao, :income_tax_filed, :iss_current, :inss_individual
]
