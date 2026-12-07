class CreateInstitutions < ActiveRecord::Migration[8.1]
  def change
    create_table :institutions do |t|
      t.string :name, null: false
      t.string :kind, null: false # "blood_bank" or "hospital"
      t.timestamps
    end

    add_index :institutions, :name, unique: true
    add_check_constraint :institutions, "kind IN ('blood_bank', 'hospital')", name: "institutions_kind_valid"

    # AD-11: close the table to Supabase's Data API (Rails is unaffected)
    reversible do |dir|
      dir.up   { execute "ALTER TABLE institutions ENABLE ROW LEVEL SECURITY" }
      dir.down { execute "ALTER TABLE institutions DISABLE ROW LEVEL SECURITY" }
    end
  end
end
