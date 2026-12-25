require "test_helper"

# FR-42 / FR-43: the audit log
class AuditEventTest < ActiveSupport::TestCase
  test "Audit.record! saves who did what, with a copy of their role and institution" do
    event = Audit.record!(actor: users(:technician), action: "test.action", entity: users(:donor), reason: "Because")
    assert_equal "technician@bbms.test", event.actor_email
    assert_equal "technician", event.actor_role
    assert_equal institutions(:colombo_bank).id, event.actor_institution_id
    assert_equal "User", event.entity_type
    assert_equal users(:donor).id, event.entity_id
    assert_equal "Because", event.reason
    assert_equal "success", event.outcome
  end

  test "secrets are never stored in the details" do
    event = Audit.record!(actor: users(:admin), action: "test.secret",
                          details: { email: "a@bbms.test", password: "Secret123", temporary_password: "Bb-xyz", token: "abc" })
    assert_equal({ "email" => "a@bbms.test" }, event.details)
  end

  test "a saved audit row can never be edited or deleted" do
    event = Audit.record!(actor: users(:admin), action: "test.readonly")
    assert_raises(ActiveRecord::ReadOnlyRecord) { event.update!(action: "changed") }
    assert_raises(ActiveRecord::ReadOnlyRecord) { event.destroy }
  end

  test "the DATABASE also refuses edits and deletes (trigger), even if Rails is bypassed" do
    event = Audit.record!(actor: users(:admin), action: "test.trigger")
    # update_all skips the Rails read-only check and goes straight to PostgreSQL
    error = assert_raises(ActiveRecord::StatementInvalid) do
      AuditEvent.where(id: event.id).update_all(action: "changed")
    end
    assert_match "append-only", error.message
  end

  test "changes_for lists only the fields that really changed" do
    user = users(:technician)
    user.update!(full_name: "Renamed Technician")
    changes = Audit.changes_for(user, :full_name, :role)
    assert_equal({ "full_name" => { "from" => "Test Technician", "to" => "Renamed Technician" } }, changes)
  end
end
