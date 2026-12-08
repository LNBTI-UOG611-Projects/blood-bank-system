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

ActiveRecord::Schema[8.1].define(version: 2026_12_08_100000) do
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
    t.check_constraint "outcome::text = ANY (ARRAY['success'::character varying, 'failure'::character varying, 'denied'::character varying]::text[])", name: "audit_events_outcome_valid"
  end

  create_table "public.institutions", force: :cascade do |t|
    t.string "name", null: false
    t.string "kind", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["name"], name: "index_institutions_on_name", unique: true
    t.check_constraint "kind::text = ANY (ARRAY['blood_bank'::character varying, 'hospital'::character varying]::text[])", name: "institutions_kind_valid"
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
    t.check_constraint "role::text = ANY (ARRAY['donor'::character varying, 'sponsor'::character varying, 'hospital_requester'::character varying, 'medical_officer'::character varying, 'technician'::character varying, 'camp_manager'::character varying, 'bank_manager'::character varying, 'admin'::character varying]::text[])", name: "users_role_valid"
  end

  add_foreign_key "public.audit_events", "public.users", column: "actor_id"
  add_foreign_key "public.users", "public.institutions"

end
