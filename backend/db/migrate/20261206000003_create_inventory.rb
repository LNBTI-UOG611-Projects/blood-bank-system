# PRD §6 — Donation, Screening event, Blood unit. State model: PRD §5.2.
class CreateInventory < ActiveRecord::Migration[8.1]
  def change
    create_table :donations do |t|
      t.references :blood_bank, null: false, foreign_key: { to_table: :institutions }
      t.references :donor, null: false, foreign_key: true
      t.references :camp, foreign_key: true
      t.datetime :collected_at, null: false
      t.string   :completion_state, null: false, default: "Completed" # Completed | Incomplete
      t.references :recorded_by, null: false, foreign_key: { to_table: :users }
      t.timestamps
    end

    create_table :screening_events do |t|
      t.references :donation, null: false, foreign_key: true
      t.string :status, null: false # Pending | Passed | Failed
      t.string :scenario_reference, null: false
      t.text   :correction_reason
      t.references :recorded_by, null: false, foreign_key: { to_table: :users }
      t.datetime :recorded_at, null: false
      t.timestamps
    end
    add_check_constraint :screening_events, "status IN ('Pending','Passed','Failed')", name: "screening_status_check"

    create_table :blood_units do |t|
      t.string :unit_code, null: false
      t.references :blood_bank, null: false, foreign_key: { to_table: :institutions }
      t.references :donation, null: false, foreign_key: true
      t.references :screening_event, foreign_key: true
      t.references :rule_set, foreign_key: true
      t.string  :blood_group, null: false
      t.string  :component, null: false
      t.integer :volume_ml, null: false
      t.datetime :collected_at, null: false
      t.datetime :expires_at
      t.string  :location, null: false
      t.string  :state, null: false, default: "PendingScreening"
      t.text    :state_reason
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :blood_units, :unit_code, unique: true
    add_index :blood_units, [:blood_bank_id, :state, :blood_group, :component], name: "index_units_for_stock"
    add_check_constraint :blood_units, "volume_ml > 0", name: "units_volume_positive"
    add_check_constraint :blood_units, "expires_at IS NULL OR expires_at > collected_at", name: "units_expiry_after_collection"
    add_check_constraint :blood_units,
      "state IN ('PendingScreening','Available','Reserved','Issued','Quarantined','Discarded','Expired','InTransit')",
      name: "units_state_check"
    add_check_constraint :blood_units, "blood_group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')", name: "units_blood_group_check"
  end
end
