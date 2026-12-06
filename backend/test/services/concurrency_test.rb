require "test_helper"

# AC-12: competing reservations for one unit commit at most once.
class ConcurrencyTest < ActiveSupport::TestCase
  self.use_transactional_tests = false

  teardown do
    tables = ApplicationRecord.connection.tables - %w[schema_migrations ar_internal_metadata]
    ApplicationRecord.connection.execute("TRUNCATE #{tables.join(', ')} RESTART IDENTITY CASCADE")
  end

  test "two technicians reserving the same unit: one wins, one gets a conflict" do
    unit = make_unit
    r1 = reviewed_request(qty: 1)
    r2 = reviewed_request(qty: 1)

    results = Queue.new
    [[r1, world[:tech1]], [r2, world[:tech2]]].map do |req, tech|
      Thread.new do
        ApplicationRecord.connection_pool.with_connection do
          Requests::ReserveUnits.call(request: req, unit_ids: [unit.id], actor: tech)
          results << :ok
        rescue Bbms::Error => e
          results << e.class
        end
      end
    end.each(&:join)

    outcomes = Array.new(2) { results.pop }
    assert_equal 1, outcomes.count(:ok), outcomes.inspect
    assert_equal 1, Reservation.active.where(blood_unit: unit).count
  end
end
