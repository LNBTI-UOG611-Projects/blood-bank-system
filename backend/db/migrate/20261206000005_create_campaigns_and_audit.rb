# PRD §6 — Campaign/message, Audit event. FR-38/39, FR-42/43.
class CreateCampaignsAndAudit < ActiveRecord::Migration[8.1]
  def up
    create_table :campaigns do |t|
      t.references :blood_bank, null: false, foreign_key: { to_table: :institutions }
      t.string :kind, null: false, default: "callup" # callup | camp_notice
      t.string :name, null: false
      t.references :camp, foreign_key: true
      t.references :rule_set, foreign_key: true
      t.string :blood_group_filter
      t.text   :template, null: false
      t.string :status, null: false, default: "Draft" # Draft | Confirmed | Sent
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.references :confirmed_by, foreign_key: { to_table: :users }
      t.datetime :confirmed_at
      t.timestamps
    end

    create_table :campaign_messages do |t|
      t.references :campaign, null: false, foreign_key: true
      t.references :donor, null: false, foreign_key: true
      t.string  :state, null: false, default: "Queued"
      t.integer :attempts, null: false, default: 0
      t.datetime :last_attempt_at
      t.string  :suppression_reason
      t.string  :response # Accepted | Declined
      t.datetime :responded_at
      t.timestamps
    end
    # FR-39: one logical message per campaign/donor.
    add_index :campaign_messages, [:campaign_id, :donor_id], unique: true
    add_check_constraint :campaign_messages, "state IN ('Queued','Suppressed','Failed','SimulatedDelivered','Replied')", name: "messages_state_check"

    create_table :audit_events do |t|
      t.references :actor, foreign_key: { to_table: :users }
      t.string :actor_role
      t.references :institution, foreign_key: true
      t.string :action, null: false
      t.string :auditable_type
      t.bigint :auditable_id
      t.string :outcome, null: false, default: "success"
      t.text   :reason
      t.jsonb  :changeset, null: false, default: {}
      t.string :correlation_id
      t.datetime :created_at, null: false
    end
    add_index :audit_events, [:auditable_type, :auditable_id]
    add_index :audit_events, :created_at

    # FR-43: audit history is append-only for the application role.
    execute <<~SQL
      CREATE OR REPLACE FUNCTION audit_events_append_only() RETURNS trigger AS $$
      BEGIN
        RAISE EXCEPTION 'audit_events is append-only';
      END;
      $$ LANGUAGE plpgsql;

      CREATE TRIGGER audit_events_no_update_delete
        BEFORE UPDATE OR DELETE ON audit_events
        FOR EACH ROW EXECUTE FUNCTION audit_events_append_only();
    SQL
  end

  def down
    execute "DROP TRIGGER IF EXISTS audit_events_no_update_delete ON audit_events"
    execute "DROP FUNCTION IF EXISTS audit_events_append_only()"
    drop_table :audit_events
    drop_table :campaign_messages
    drop_table :campaigns
  end
end
