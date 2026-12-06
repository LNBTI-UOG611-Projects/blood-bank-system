ENV["RAILS_ENV"] ||= "test"
require_relative "../config/environment"
require "rails/test_help"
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
