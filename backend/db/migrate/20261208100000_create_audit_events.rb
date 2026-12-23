# FR-42 / FR-43: one row for every important action (who, what, when, why).
# Rows are only ever ADDED: the trigger below blocks UPDATE and DELETE in the database itself.
class CreateAuditEvents < ActiveRecord::Migration[8.1]
  def change
    create_table :audit_events do |t|
      # Who did it (copied at that moment, so the record stays true even if the user changes later)
      t.references :actor, null: true, foreign_key: { to_table: :users } # nil = not logged in (e.g. failed login)
      t.string  :actor_email
      t.string  :actor_role
      t.bigint  :actor_institution_id

      # What happened, to which record
      t.string  :action,      null: false              # e.g. "user.created", "user.disabled"
      t.string  :entity_type                           # e.g. "User"
      t.bigint  :entity_id
      t.string  :outcome,     null: false, default: "success"
      t.text    :reason                                # required for some actions (e.g. disable)
      t.jsonb   :details,     null: false, default: {} # small, safe before/after values — never passwords
      t.string  :ip_address

      t.datetime :created_at, null: false              # no updated_at: rows never change
    end

    add_index :audit_events, :created_at
    add_index :audit_events, :action
    add_index :audit_events, [:entity_type, :entity_id]
    add_index :audit_events, :actor_institution_id
    add_check_constraint :audit_events, "outcome IN ('success', 'failure', 'denied')",
                         name: "audit_events_outcome_valid"

    reversible do |dir|
      dir.up do
        # AD-11: hide the table from Supabase's Data API
        execute "ALTER TABLE audit_events ENABLE ROW LEVEL SECURITY"

        # FR-43: append-only, enforced by PostgreSQL (even a bug in Rails cannot edit history)
        execute <<~SQL
          CREATE OR REPLACE FUNCTION audit_events_append_only() RETURNS trigger AS $$
          BEGIN
            RAISE EXCEPTION 'audit_events is append-only (FR-43)';
          END;
          $$ LANGUAGE plpgsql;

          CREATE TRIGGER audit_events_no_update_delete
            BEFORE UPDATE OR DELETE ON audit_events
            FOR EACH ROW EXECUTE FUNCTION audit_events_append_only();
        SQL
      end

      dir.down do
        execute "DROP TRIGGER IF EXISTS audit_events_no_update_delete ON audit_events"
        execute "DROP FUNCTION IF EXISTS audit_events_append_only()"
      end
    end
  end
end
