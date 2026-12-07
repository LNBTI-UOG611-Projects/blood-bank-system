class CreateUsers < ActiveRecord::Migration[8.1]
  def change
    create_table :users do |t|
      t.string   :email,           null: false
      t.string   :password_digest, null: false
      t.string   :full_name,       null: false
      t.string   :role,            null: false
      t.boolean  :active,          null: false, default: true
      t.references :institution,   null: true, foreign_key: true # donors, sponsors, admin: none
      t.integer  :session_version, null: false, default: 0       # AD-5: bump to log out everywhere
      t.datetime :disabled_at
      t.timestamps
    end

    add_index :users, :email, unique: true
    add_check_constraint :users,
                         "role IN ('donor','sponsor','hospital_requester','medical_officer','technician','camp_manager','bank_manager','admin')",
                         name: "users_role_valid"

    reversible do |dir|
      dir.up   { execute "ALTER TABLE users ENABLE ROW LEVEL SECURITY" }
      dir.down { execute "ALTER TABLE users DISABLE ROW LEVEL SECURITY" }
    end
  end
end
