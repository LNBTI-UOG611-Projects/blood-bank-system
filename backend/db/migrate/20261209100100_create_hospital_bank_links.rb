# Step 9.3 (schema v1, table 3): which blood banks a hospital may request blood from (FR-02, FR-25).
class CreateHospitalBankLinks < ActiveRecord::Migration[8.1]
  def change
    create_table :hospital_bank_links do |t|
      t.references :hospital,   null: false, foreign_key: { to_table: :institutions }
      t.references :blood_bank, null: false, foreign_key: { to_table: :institutions }
      t.boolean :active, null: false, default: true # switched off instead of deleted, so history stays
      t.timestamps
    end

    add_index :hospital_bank_links, [:hospital_id, :blood_bank_id], unique: true
    add_check_constraint :hospital_bank_links, "hospital_id <> blood_bank_id", name: "hospital_bank_links_not_self"

    # AD-11: hide the table from Supabase's Data API
    reversible do |dir|
      dir.up   { execute "ALTER TABLE hospital_bank_links ENABLE ROW LEVEL SECURITY" }
      dir.down { execute "ALTER TABLE hospital_bank_links DISABLE ROW LEVEL SECURITY" }
    end
  end
end
