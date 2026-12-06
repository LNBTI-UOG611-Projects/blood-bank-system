# PRD §6 — Account and role assignment, Institution.
class CreateIdentityAndInstitutions < ActiveRecord::Migration[8.1]
  def change
    create_table :institutions do |t|
      t.string  :kind, null: false # blood_bank | hospital
      t.string  :name, null: false
      t.string  :district
      t.boolean :active, null: false, default: true
      t.boolean :synthetic, null: false, default: true
      t.timestamps
    end
    add_index :institutions, [:kind, :name], unique: true
    add_check_constraint :institutions, "kind IN ('blood_bank','hospital')", name: "institutions_kind_check"

    # Authorized hospital → blood bank service relationships (FR-02).
    create_table :service_links do |t|
      t.references :blood_bank, null: false, foreign_key: { to_table: :institutions }
      t.references :hospital,   null: false, foreign_key: { to_table: :institutions }
      t.boolean :active, null: false, default: true
      t.timestamps
    end
    add_index :service_links, [:blood_bank_id, :hospital_id], unique: true

    create_table :users do |t|
      t.string  :email, null: false
      t.string  :password_digest, null: false
      t.string  :full_name, null: false
      t.string  :role, null: false
      t.references :institution, foreign_key: true
      t.boolean :active, null: false, default: true
      t.datetime :disabled_at
      # Incremented on logout, disable, or password reset to revoke issued tokens.
      t.integer :session_version, null: false, default: 0
      t.string  :reset_token_digest
      t.datetime :reset_sent_at
      t.boolean :synthetic, null: false, default: true
      t.timestamps
    end
    add_index :users, "lower(email)", unique: true, name: "index_users_on_lower_email"
    add_check_constraint :users,
      "role IN ('donor','sponsor','hospital_requester','medical_officer','technician','camp_manager','bank_manager','admin')",
      name: "users_role_check"

    # PRD §6 Operational rule set — seeded synthetic values (A-5). Versioning is Should (FR-45).
    create_table :rule_sets do |t|
      t.string  :version, null: false
      t.string  :label, null: false
      t.string  :source, null: false, default: "Synthetic prototype fixture — not clinical policy"
      t.jsonb   :values, null: false, default: {}
      t.boolean :active, null: false, default: false
      t.references :activated_by, foreign_key: { to_table: :users }
      t.datetime :activated_at
      t.timestamps
    end
    add_index :rule_sets, :version, unique: true
    add_index :rule_sets, :active, unique: true, where: "active", name: "index_rule_sets_single_active"
  end
end
