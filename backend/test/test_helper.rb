ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"

# ---------- Safety lock (AD-12) ----------
# Tests delete and rewrite table data. They must NEVER run against Supabase.
db = ActiveRecord::Base.connection_db_config.configuration_hash
unless db[:database].to_s.end_with?("_test") && !db[:host].to_s.include?("supabase")
  abort "STOP: tests may only use a local *_test database (got #{db[:database].inspect} on #{db[:host].inspect}). " \
        "Set TEST_DATABASE_URL in backend/.env to your local PostgreSQL."
end

require "rails/test_help"

module ActiveSupport
  class TestCase
    # Tests run one after another (not in parallel): the login rate limit
    # is shared, and the suite is small enough to stay fast.

    # Load the synthetic test data in test/fixtures/*.yml before every test
    fixtures :all
  end
end

# Helpers for API (integration) tests
class ActionDispatch::IntegrationTest
  setup do
    # Fresh rate-limit counters, so earlier tests' logins never cause 429
    Api::V1::SessionsController::LOGIN_LIMIT_STORE.clear
    Api::V1::RegistrationsController::REGISTER_LIMIT_STORE.clear
    Api::V1::ProfilesController::PASSWORD_LIMIT_STORE.clear
  end

  PASSWORD = "Synthetic#2026".freeze

  # Act as a logged-in user without calling /auth/login every time
  def auth(user)
    { "Authorization" => "Bearer #{AuthToken.issue(user)}" }
  end

  def json
    response.parsed_body
  end

  def last_audit
    AuditEvent.order(:id).last
  end
end
