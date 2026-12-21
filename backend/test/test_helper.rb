ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"

# Tests recreate table data and must never run against Supabase.
database = ActiveRecord::Base.connection_db_config.configuration_hash
unless database[:database].to_s.end_with?("_test") && !database[:host].to_s.include?("supabase")
  abort "STOP: tests require a local *_test PostgreSQL database " \
        "(got #{database[:database].inspect} on #{database[:host].inspect})."
end

require "rails/test_help"

module ActiveSupport
  class TestCase
    # Run tests in parallel with specified workers
    parallelize(workers: 1)

    # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical order.
    fixtures :all

    # Add more helper methods to be used by all tests here...
  end
end
