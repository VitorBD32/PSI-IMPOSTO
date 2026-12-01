ENV["RAILS_ENV"] ||= "test"
ENV["GOOGLE_CLIENT_ID"] ||= "test-client-id"
ENV["GOOGLE_CLIENT_SECRET"] ||= "test-client-secret"
require_relative "../config/environment"

OmniAuth.config.test_mode = true
OmniAuth.config.logger = Logger.new(File::NULL)
require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: 1)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    setup do
      RATE_LIMIT_STORE.clear
    end

    def sign_in(user = users(:ana), password: "senha-segura-12")
      post login_path, params: { email: user.email, password: password }
    end
  end
end
