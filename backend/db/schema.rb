# This file is auto-generated from the current state of the database. Instead
# of editing this file, please use the migrations feature of Active Record to
# incrementally modify your database, and then regenerate this schema definition.
#
# This file is the source Rails uses to define your schema when running `bin/rails
# db:schema:load`. When creating a new database, `bin/rails db:schema:load` tends to
# be faster and is potentially less error prone than running all of your
# migrations from scratch. Old migrations may fail to apply correctly if those
# migrations use external dependencies or application code.
#
# It's strongly recommended that you check this file into your version control system.

ActiveRecord::Schema[8.1].define(version: 2026_12_14_000000) do
  create_schema "extensions"

  # These are extensions that must be enabled in order to support this database
  enable_extension "extensions.pg_stat_statements"
  enable_extension "extensions.pgcrypto"
  enable_extension "extensions.uuid-ossp"
  enable_extension "pg_catalog.plpgsql"
  enable_extension "vault.supabase_vault"

  create_table "public.audit_events", force: :cascade do |t|
    t.bigint "actor_id"
    t.string "actor_email"
    t.string "actor_role"
    t.bigint "actor_institution_id"
    t.string "action", null: false
    t.string "entity_type"
    t.bigint "entity_id"
    t.string "outcome", default: "success", null: false
    t.text "reason"
    t.jsonb "details", default: {}, null: false
    t.string "ip_address"
    t.datetime "created_at", null: false
    t.index ["action"], name: "index_audit_events_on_action"
    t.index ["actor_id"], name: "index_audit_events_on_actor_id"
    t.index ["actor_institution_id"], name: "index_audit_events_on_actor_institution_id"
    t.index ["created_at"], name: "index_audit_events_on_created_at"
    t.index ["entity_type", "entity_id"], name: "index_audit_events_on_entity_type_and_entity_id"
    t.check_constraint "outcome::text = ANY (ARRAY['success'::character varying::text, 'failure'::character varying::text, 'denied'::character varying::text])", name: "audit_events_outcome_valid"
  end

  create_table "public.blood_camps", force: :cascade do |t|
    t.bigint "blood_bank_id", null: false
    t.string "name", null: false
    t.bigint "managed_by", null: false
    t.bigint "approved_by"
    t.datetime "approved_at"
    t.string "organiser_name"
    t.string "organiser_phone"
    t.datetime "starts_at", null: false
    t.datetime "ends_at", null: false
    t.string "venue", null: false
    t.string "district", null: false
    t.integer "expected_donors"
    t.integer "capacity"
    t.string "status", default: "draft", null: false
    t.text "rejection_reason"
    t.text "cancellation_reason"
    t.integer "attended_count"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blood_bank_id"], name: "index_blood_camps_on_blood_bank_id"
    t.check_constraint "(status::text <> ALL (ARRAY['published'::character varying, 'completed'::character varying]::text[])) OR approved_by IS NOT NULL", name: "blood_camps_published_needs_approver"
    t.check_constraint "attended_count IS NULL OR attended_count >= 0", name: "blood_camps_attended_count_valid"
    t.check_constraint "capacity IS NULL OR capacity > 0", name: "blood_camps_capacity_valid"
    t.check_constraint "ends_at > starts_at", name: "blood_camps_ends_after_starts"
    t.check_constraint "expected_donors IS NULL OR expected_donors >= 0", name: "blood_camps_expected_donors_valid"
    t.check_constraint "status::text <> 'cancelled'::text OR cancellation_reason IS NOT NULL", name: "blood_camps_cancel_needs_reason"
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying, 'pending_approval'::character varying, 'published'::character varying, 'completed'::character varying, 'cancelled'::character varying]::text[])", name: "blood_camps_status_valid"
  end

  create_table "public.donors", force: :cascade do |t|
    t.bigint "user_id"
    t.string "full_name", null: false
    t.date "date_of_birth", null: false
    t.string "sex", null: false
    t.string "blood_group"
    t.string "phone", null: false
    t.string "district", null: false
    t.boolean "sms_consent", default: false, null: false
    t.string "consent_source"
    t.datetime "consent_at"
    t.boolean "do_not_contact", default: false, null: false
    t.datetime "opted_out_at"
    t.boolean "callup_suppressed", default: false, null: false
    t.string "status", default: "active", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["phone"], name: "index_donors_on_phone", unique: true
    t.index ["user_id"], name: "index_donors_on_user_id", unique: true
    t.check_constraint "blood_group IS NULL OR (blood_group::text = ANY (ARRAY['A+'::character varying, 'A-'::character varying, 'B+'::character varying, 'B-'::character varying, 'AB+'::character varying, 'AB-'::character varying, 'O+'::character varying, 'O-'::character varying]::text[]))", name: "donors_blood_group_valid"
    t.check_constraint "consent_source IS NULL OR (consent_source::text = ANY (ARRAY['self_registration'::character varying, 'staff_form'::character varying, 'camp_form'::character varying]::text[]))", name: "donors_consent_source_valid"
    t.check_constraint "sex::text = ANY (ARRAY['male'::character varying, 'female'::character varying]::text[])", name: "donors_sex_valid"
    t.check_constraint "sms_consent = false OR consent_at IS NOT NULL", name: "donors_consent_needs_time"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'inactive'::character varying]::text[])", name: "donors_status_valid"
  end

  create_table "public.hospital_bank_links", force: :cascade do |t|
    t.bigint "hospital_id", null: false
    t.bigint "blood_bank_id", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blood_bank_id"], name: "index_hospital_bank_links_on_blood_bank_id"
    t.index ["hospital_id", "blood_bank_id"], name: "index_hospital_bank_links_on_hospital_id_and_blood_bank_id", unique: true
    t.index ["hospital_id"], name: "index_hospital_bank_links_on_hospital_id"
    t.check_constraint "hospital_id <> blood_bank_id", name: "hospital_bank_links_not_self"
  end

  create_table "public.institutions", force: :cascade do |t|
    t.string "name", null: false
    t.string "kind", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.string "district"
    t.string "phone"
    t.string "bank_type"
    t.boolean "active", default: true, null: false
    t.index ["name"], name: "index_institutions_on_name", unique: true
    t.check_constraint "bank_type IS NULL OR kind::text = 'blood_bank'::text AND (bank_type::text = ANY (ARRAY['national_centre'::character varying::text, 'cluster_centre'::character varying::text, 'hospital_bank'::character varying::text]))", name: "institutions_bank_type_valid"
    t.check_constraint "kind::text = ANY (ARRAY['blood_bank'::character varying::text, 'hospital'::character varying::text])", name: "institutions_kind_valid"
  end

  create_table "public.users", force: :cascade do |t|
    t.string "email", null: false
    t.string "password_digest", null: false
    t.string "full_name", null: false
    t.string "role", null: false
    t.boolean "active", default: true, null: false
    t.bigint "institution_id"
    t.integer "session_version", default: 0, null: false
    t.datetime "disabled_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["institution_id"], name: "index_users_on_institution_id"
    t.check_constraint "role::text = ANY (ARRAY['donor'::character varying::text, 'sponsor'::character varying::text, 'hospital_requester'::character varying::text, 'medical_officer'::character varying::text, 'technician'::character varying::text, 'camp_manager'::character varying::text, 'bank_manager'::character varying::text, 'admin'::character varying::text])", name: "users_role_valid"
  end

  add_foreign_key "public.audit_events", "public.users", column: "actor_id"
  add_foreign_key "public.blood_camps", "public.institutions", column: "blood_bank_id"
  add_foreign_key "public.blood_camps", "public.users", column: "approved_by"
  add_foreign_key "public.blood_camps", "public.users", column: "managed_by"
  add_foreign_key "public.donors", "public.users"
  add_foreign_key "public.hospital_bank_links", "public.institutions", column: "blood_bank_id"
  add_foreign_key "public.hospital_bank_links", "public.institutions", column: "hospital_id"
  add_foreign_key "public.users", "public.institutions"

end
