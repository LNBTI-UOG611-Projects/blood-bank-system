ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"

# The suite truncates tables. Refuse to run against anything that is not a
# dedicated *_test database (for example the shared Supabase project).
test_db = ActiveRecord::Base.connection_db_config.database.to_s
unless test_db.end_with?("_test")
  abort "Refusing to run tests against database '#{test_db}'. Set TEST_DATABASE_URL to a disposable *_test database."
end
require_relative "support/world"

module ActiveSupport
  class TestCase
    include World
    # Serial by default: several tests exercise row locks and concurrency.
    parallelize(workers: 1)
  end
end

class ActionDispatch::IntegrationTest
  def auth_headers(user)
    { "Authorization" => "Bearer #{SessionToken.issue(user)}" }
  end

  def json = JSON.parse(response.body)
end
