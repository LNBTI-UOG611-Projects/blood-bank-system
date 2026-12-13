# TEMPORARY
class CreateBloodCamps < ActiveRecord::Migration[8.1]
  def change
    create_table :blood_camps do |t|
      t.references :blood_bank, null: false, foreign_key: { to_table: :institutions }
      t.string   :name,             null: false
      t.bigint   :managed_by,       null: false # camp manager (users.id)
      t.bigint   :approved_by                   # medical officer (users.id)
      t.datetime :approved_at
      t.string   :organiser_name
      t.string   :organiser_phone
      t.datetime :starts_at,        null: false
      t.datetime :ends_at,          null: false
      t.string   :venue,            null: false
      t.string   :district,         null: false
      t.integer  :expected_donors
      t.integer  :capacity
      t.string   :status,           null: false, default: "draft"
      t.text     :rejection_reason
      t.text     :cancellation_reason
      t.integer  :attended_count
      t.timestamps
    end

    add_foreign_key :blood_camps, :users, column: :managed_by
    add_foreign_key :blood_camps, :users, column: :approved_by

    add_check_constraint :blood_camps, "ends_at > starts_at", name: "blood_camps_ends_after_starts"
    add_check_constraint :blood_camps, "expected_donors IS NULL OR expected_donors >= 0", name: "blood_camps_expected_donors_valid"
    add_check_constraint :blood_camps, "capacity IS NULL OR capacity > 0", name: "blood_camps_capacity_valid"
    add_check_constraint :blood_camps, "attended_count IS NULL OR attended_count >= 0", name: "blood_camps_attended_count_valid"
    add_check_constraint :blood_camps,
                         "status IN ('draft','pending_approval','published','completed','cancelled')",
                         name: "blood_camps_status_valid"
    add_check_constraint :blood_camps, "status <> 'cancelled' OR cancellation_reason IS NOT NULL",
                         name: "blood_camps_cancel_needs_reason"
    add_check_constraint :blood_camps, "status NOT IN ('published','completed') OR approved_by IS NOT NULL",
                         name: "blood_camps_published_needs_approver"

    reversible do |dir|
      dir.up   { execute "ALTER TABLE blood_camps ENABLE ROW LEVEL SECURITY" }
      dir.down { execute "ALTER TABLE blood_camps DISABLE ROW LEVEL SECURITY" }
    end
  end
end