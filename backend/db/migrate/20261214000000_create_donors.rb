# TEMPORARY (demo only, agreed with Amanda). Schema v1, table 6: donors (FR-05, FR-37).
class CreateDonors < ActiveRecord::Migration[8.1]
  def change
    create_table :donors do |t|
      t.references :user, null: true, foreign_key: true, index: { unique: true }
      t.string   :full_name,     null: false
      t.date     :date_of_birth, null: false
      t.string   :sex,           null: false
      t.string   :blood_group
      t.string   :phone,         null: false
      t.string   :district,      null: false
      t.boolean  :sms_consent,   null: false, default: false
      t.string   :consent_source
      t.datetime :consent_at
      t.boolean  :do_not_contact, null: false, default: false
      t.datetime :opted_out_at
      t.boolean  :callup_suppressed, null: false, default: false
      t.string   :status,        null: false, default: "active"
      t.timestamps
    end

    add_index :donors, :phone, unique: true

    add_check_constraint :donors, "sex IN ('male','female')", name: "donors_sex_valid"
    add_check_constraint :donors,
                         "blood_group IS NULL OR blood_group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')",
                         name: "donors_blood_group_valid"
    add_check_constraint :donors,
                         "consent_source IS NULL OR consent_source IN ('self_registration','staff_form','camp_form')",
                         name: "donors_consent_source_valid"
    add_check_constraint :donors, "status IN ('active','inactive')", name: "donors_status_valid"
    add_check_constraint :donors, "sms_consent = false OR consent_at IS NOT NULL", name: "donors_consent_needs_time"

    reversible do |dir|
      dir.up   { execute "ALTER TABLE donors ENABLE ROW LEVEL SECURITY" }
      dir.down { execute "ALTER TABLE donors DISABLE ROW LEVEL SECURITY" }
    end
  end
end