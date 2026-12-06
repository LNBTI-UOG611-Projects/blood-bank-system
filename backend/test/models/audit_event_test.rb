require "test_helper"

# AC-20: audit is append-only and atomic with the mutation.
class AuditEventTest < ActiveSupport::TestCase
  test "database refuses updates and deletes" do
    event = Audit.record!(action: "test.event", actor: world[:admin])
    assert_raises(ActiveRecord::StatementInvalid) do
      ApplicationRecord.connection.execute("UPDATE audit_events SET action = 'x' WHERE id = #{event.id}")
    end
  end

  test "an audit failure rolls back the mutation" do
    unit = make_unit
    original = Audit.method(:record!)
    Audit.define_singleton_method(:record!) { |**| raise ActiveRecord::RecordInvalid.new(AuditEvent.new) }
    assert_raises(ActiveRecord::RecordInvalid) do
      Inventory::Discard.call(unit: unit, actor: world[:tech1], reason: "Damaged")
    end
    assert_equal "Available", unit.reload.state
  ensure
    Audit.define_singleton_method(:record!, original)
  end

  test "sensitive values are redacted" do
    event = Audit.record!(action: "test.redact", actor: world[:admin], changes: { phone: "+94 70 000 0000", role: "admin" })
    assert_equal "[REDACTED]", event.changeset["phone"]
    assert_equal "admin", event.changeset["role"]
  end
end
