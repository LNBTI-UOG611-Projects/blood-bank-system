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

ActiveRecord::Schema[8.1].define(version: 2026_12_17_100000) do
  create_schema "extensions"

  # These are extensions that must be enabled in order to support this database
  enable_extension "extensions.pg_stat_statements"
  enable_extension "extensions.pgcrypto"
  enable_extension "extensions.uuid-ossp"
  enable_extension "pg_catalog.plpgsql"
  enable_extension "vault.supabase_vault"

  create_table "public.appointments", force: :cascade do |t|
    t.bigint "donor_id", null: false
    t.bigint "blood_bank_id"
    t.bigint "camp_id"
    t.datetime "scheduled_at", null: false
    t.string "status", default: "booked", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blood_bank_id"], name: "index_appointments_on_blood_bank_id"
    t.index ["camp_id"], name: "index_appointments_on_camp_id"
    t.index ["donor_id", "camp_id"], name: "index_appointments_one_per_camp", unique: true, where: "((camp_id IS NOT NULL) AND ((status)::text <> 'cancelled'::text))"
    t.index ["donor_id"], name: "index_appointments_on_donor_id"
    t.check_constraint "num_nonnulls(blood_bank_id, camp_id) = 1", name: "appointments_bank_or_camp"
    t.check_constraint "status::text = ANY (ARRAY['booked'::character varying, 'attended'::character varying, 'cancelled'::character varying, 'no_show'::character varying]::text[])", name: "appointments_status_valid"
  end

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

  create_table "public.blood_issues", force: :cascade do |t|
    t.bigint "blood_request_id", null: false
    t.bigint "blood_unit_id", null: false
    t.bigint "reservation_id", null: false
    t.bigint "initiated_by", null: false
    t.datetime "initiated_at", null: false
    t.bigint "confirmed_by"
    t.datetime "confirmed_at"
    t.string "status", default: "initiated", null: false
    t.string "outcome"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blood_request_id"], name: "index_blood_issues_on_blood_request_id"
    t.index ["blood_unit_id"], name: "index_blood_issues_one_per_unit", unique: true, where: "((status)::text <> 'cancelled'::text)"
    t.index ["reservation_id"], name: "index_blood_issues_one_per_reservation", unique: true, where: "((status)::text <> 'cancelled'::text)"
    t.check_constraint "confirmed_by IS NULL OR confirmed_by <> initiated_by", name: "blood_issues_two_people"
    t.check_constraint "status::text = ANY (ARRAY['initiated'::character varying, 'confirmed'::character varying, 'cancelled'::character varying]::text[])", name: "blood_issues_status_valid"
  end

  create_table "public.blood_requests", force: :cascade do |t|
    t.bigint "hospital_id", null: false
    t.bigint "blood_bank_id", null: false
    t.bigint "requested_by", null: false
    t.string "ward"
    t.string "reference_code"
    t.string "blood_group", null: false
    t.string "component_type", null: false
    t.integer "quantity_requested", null: false
    t.integer "quantity_reserved", default: 0, null: false
    t.integer "quantity_issued", default: 0, null: false
    t.string "urgency", null: false
    t.datetime "tier_entered_at", null: false
    t.datetime "needed_by"
    t.string "status", default: "submitted", null: false
    t.text "note"
    t.text "rejection_reason"
    t.text "cancellation_reason"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blood_bank_id", "status", "urgency", "tier_entered_at", "id"], name: "index_blood_requests_queue"
    t.index ["hospital_id"], name: "index_blood_requests_on_hospital_id"
    t.check_constraint "(quantity_reserved + quantity_issued) <= quantity_requested", name: "blood_requests_quantity_invariant"
    t.check_constraint "blood_group::text = ANY (ARRAY['A+'::character varying, 'A-'::character varying, 'B+'::character varying, 'B-'::character varying, 'AB+'::character varying, 'AB-'::character varying, 'O+'::character varying, 'O-'::character varying]::text[])", name: "blood_requests_blood_group_valid"
    t.check_constraint "component_type::text = ANY (ARRAY['whole_blood'::character varying, 'red_cells'::character varying, 'plasma'::character varying, 'platelets'::character varying]::text[])", name: "blood_requests_component_valid"
    t.check_constraint "quantity_requested > 0", name: "blood_requests_quantity_positive"
    t.check_constraint "quantity_reserved >= 0 AND quantity_issued >= 0", name: "blood_requests_counters_not_negative"
    t.check_constraint "status::text = ANY (ARRAY['submitted'::character varying, 'under_review'::character varying, 'waiting_for_stock'::character varying, 'partially_reserved'::character varying, 'reserved'::character varying, 'partially_issued'::character varying, 'fulfilled'::character varying, 'rejected'::character varying, 'cancellation_requested'::character varying, 'cancelled'::character varying, 'closed_partially_fulfilled'::character varying]::text[])", name: "blood_requests_status_valid"
    t.check_constraint "urgency::text = ANY (ARRAY['high'::character varying, 'standard'::character varying]::text[])", name: "blood_requests_urgency_valid"
  end

  create_table "public.blood_units", force: :cascade do |t|
    t.string "unit_code", null: false
    t.bigint "donation_id", null: false
    t.bigint "blood_bank_id", null: false
    t.string "blood_group", null: false
    t.string "component_type", null: false
    t.integer "volume_ml", null: false
    t.datetime "collected_at", null: false
    t.datetime "expires_at", null: false
    t.string "storage_location"
    t.string "screening_status", default: "pending", null: false
    t.string "status", default: "pending_screening", null: false
    t.bigint "rule_set_id", null: false
    t.bigint "created_by", null: false
    t.text "discard_reason"
    t.bigint "discarded_by"
    t.datetime "discarded_at"
    t.integer "lock_version", default: 0, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blood_bank_id", "status", "blood_group", "component_type"], name: "index_blood_units_stock"
    t.index ["donation_id"], name: "index_blood_units_on_donation_id"
    t.index ["expires_at"], name: "index_blood_units_on_expires_at"
    t.index ["rule_set_id"], name: "index_blood_units_on_rule_set_id"
    t.index ["unit_code"], name: "index_blood_units_on_unit_code", unique: true
    t.check_constraint "blood_group::text = ANY (ARRAY['A+'::character varying, 'A-'::character varying, 'B+'::character varying, 'B-'::character varying, 'AB+'::character varying, 'AB-'::character varying, 'O+'::character varying, 'O-'::character varying]::text[])", name: "blood_units_blood_group_valid"
    t.check_constraint "component_type::text = ANY (ARRAY['whole_blood'::character varying, 'red_cells'::character varying, 'plasma'::character varying, 'platelets'::character varying]::text[])", name: "blood_units_component_valid"
    t.check_constraint "expires_at > collected_at", name: "blood_units_expiry_after_collection"
    t.check_constraint "screening_status::text = ANY (ARRAY['pending'::character varying, 'passed'::character varying, 'failed'::character varying]::text[])", name: "blood_units_screening_valid"
    t.check_constraint "status::text <> 'available'::text OR screening_status::text = 'passed'::text", name: "blood_units_available_needs_passed"
    t.check_constraint "status::text <> 'discarded'::text OR discard_reason IS NOT NULL AND discarded_at IS NOT NULL", name: "blood_units_discard_needs_reason"
    t.check_constraint "status::text = ANY (ARRAY['pending_screening'::character varying, 'available'::character varying, 'reserved'::character varying, 'issued'::character varying, 'discarded'::character varying, 'expired'::character varying, 'quarantined'::character varying]::text[])", name: "blood_units_status_valid"
    t.check_constraint "volume_ml > 0", name: "blood_units_volume_positive"
  end

  create_table "public.camp_sponsorships", force: :cascade do |t|
    t.bigint "camp_id", null: false
    t.bigint "sponsor_id", null: false
    t.string "support_type", null: false
    t.text "description", null: false
    t.string "quantity_detail"
    t.date "delivery_date"
    t.string "status", default: "proposed", null: false
    t.bigint "decided_by"
    t.datetime "decided_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["camp_id"], name: "index_camp_sponsorships_on_camp_id"
    t.index ["sponsor_id"], name: "index_camp_sponsorships_on_sponsor_id"
    t.check_constraint "status::text = ANY (ARRAY['proposed'::character varying, 'accepted'::character varying, 'declined'::character varying, 'withdrawn'::character varying, 'fulfilled'::character varying]::text[])", name: "camp_sponsorships_status_valid"
    t.check_constraint "support_type::text = ANY (ARRAY['publicity'::character varying, 'refreshments'::character varying, 'venue'::character varying, 'transport'::character varying, 'other'::character varying]::text[])", name: "camp_sponsorships_support_type_valid"
  end

  create_table "public.donations", force: :cascade do |t|
    t.bigint "donor_id", null: false
    t.bigint "blood_bank_id", null: false
    t.bigint "camp_id"
    t.bigint "appointment_id"
    t.bigint "assessed_by"
    t.bigint "collected_by", null: false
    t.datetime "collected_at", null: false
    t.decimal "weight_kg", precision: 5, scale: 1
    t.decimal "haemoglobin", precision: 4, scale: 1
    t.string "precheck_outcome", null: false
    t.integer "volume_ml"
    t.string "status", default: "completed", null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["appointment_id"], name: "index_donations_on_appointment_id", unique: true
    t.index ["blood_bank_id", "collected_at"], name: "index_donations_on_blood_bank_id_and_collected_at"
    t.index ["camp_id"], name: "index_donations_on_camp_id"
    t.index ["donor_id", "collected_at"], name: "index_donations_on_donor_id_and_collected_at"
    t.check_constraint "haemoglobin IS NULL OR haemoglobin > 0::numeric", name: "donations_haemoglobin_positive"
    t.check_constraint "precheck_outcome::text = ANY (ARRAY['passed'::character varying, 'deferred'::character varying]::text[])", name: "donations_precheck_valid"
    t.check_constraint "status::text = ANY (ARRAY['completed'::character varying, 'incomplete'::character varying]::text[])", name: "donations_status_valid"
    t.check_constraint "volume_ml IS NULL OR volume_ml > 0", name: "donations_volume_positive"
    t.check_constraint "weight_kg IS NULL OR weight_kg > 0::numeric", name: "donations_weight_positive"
  end

  create_table "public.donor_deferrals", force: :cascade do |t|
    t.bigint "donor_id", null: false
    t.bigint "recorded_by", null: false
    t.string "category_code", null: false
    t.date "start_date", null: false
    t.date "end_date"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["donor_id", "end_date"], name: "index_donor_deferrals_on_donor_id_and_end_date"
    t.check_constraint "end_date IS NULL OR end_date >= start_date", name: "donor_deferrals_dates_valid"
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
    t.check_constraint "bank_type IS NULL OR kind::text = 'blood_bank'::text AND (bank_type::text = ANY (ARRAY['national_centre'::character varying, 'cluster_centre'::character varying, 'hospital_bank'::character varying]::text[]))", name: "institutions_bank_type_valid"
    t.check_constraint "kind::text = ANY (ARRAY['blood_bank'::character varying, 'hospital'::character varying]::text[])", name: "institutions_kind_valid"
  end

  create_table "public.reservations", force: :cascade do |t|
    t.bigint "blood_request_id", null: false
    t.bigint "blood_unit_id", null: false
    t.bigint "reserved_by", null: false
    t.datetime "reserved_at", null: false
    t.datetime "expires_at", null: false
    t.string "status", default: "active", null: false
    t.bigint "released_by"
    t.text "release_reason"
    t.datetime "released_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blood_request_id"], name: "index_reservations_on_blood_request_id"
    t.index ["blood_unit_id"], name: "index_reservations_on_blood_unit_id"
    t.index ["blood_unit_id"], name: "index_reservations_one_active_per_unit", unique: true, where: "((status)::text = 'active'::text)"
    t.check_constraint "expires_at > reserved_at", name: "reservations_expiry_after_start"
    t.check_constraint "status::text <> 'cancelled'::text OR release_reason IS NOT NULL", name: "reservations_cancel_needs_reason"
    t.check_constraint "status::text = ANY (ARRAY['active'::character varying, 'issued'::character varying, 'cancelled'::character varying, 'expired'::character varying]::text[])", name: "reservations_status_valid"
  end

  create_table "public.rule_sets", force: :cascade do |t|
    t.integer "version", null: false
    t.string "label", null: false
    t.jsonb "settings", default: {}, null: false
    t.string "status", default: "draft", null: false
    t.bigint "created_by", null: false
    t.bigint "activated_by"
    t.datetime "activated_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["status"], name: "index_rule_sets_one_active", unique: true, where: "((status)::text = 'active'::text)"
    t.index ["version"], name: "index_rule_sets_on_version", unique: true
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying, 'active'::character varying, 'retired'::character varying]::text[])", name: "rule_sets_status_valid"
  end

  create_table "public.screening_events", force: :cascade do |t|
    t.bigint "blood_unit_id", null: false
    t.string "status", null: false
    t.string "source_reference", null: false
    t.text "correction_reason"
    t.bigint "recorded_by", null: false
    t.datetime "recorded_at", null: false
    t.datetime "created_at", null: false
    t.index ["blood_unit_id", "recorded_at"], name: "index_screening_events_on_blood_unit_id_and_recorded_at"
    t.check_constraint "status::text = ANY (ARRAY['pending'::character varying, 'passed'::character varying, 'failed'::character varying]::text[])", name: "screening_events_status_valid"
  end

  create_table "public.sms_campaigns", force: :cascade do |t|
    t.bigint "blood_bank_id", null: false
    t.string "campaign_type", null: false
    t.bigint "camp_id"
    t.string "blood_group"
    t.string "district"
    t.bigint "rule_set_id"
    t.text "message_template", null: false
    t.integer "target_count", default: 0, null: false
    t.string "status", default: "draft", null: false
    t.bigint "created_by", null: false
    t.bigint "approved_by"
    t.datetime "approved_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["blood_bank_id"], name: "index_sms_campaigns_on_blood_bank_id"
    t.index ["camp_id"], name: "index_sms_campaigns_on_camp_id"
    t.index ["rule_set_id"], name: "index_sms_campaigns_on_rule_set_id"
    t.check_constraint "blood_group IS NULL OR (blood_group::text = ANY (ARRAY['A+'::character varying, 'A-'::character varying, 'B+'::character varying, 'B-'::character varying, 'AB+'::character varying, 'AB-'::character varying, 'O+'::character varying, 'O-'::character varying]::text[]))", name: "sms_campaigns_blood_group_valid"
    t.check_constraint "campaign_type::text = 'camp_notice'::text AND camp_id IS NOT NULL AND blood_group IS NULL OR campaign_type::text = 'call_up'::text AND blood_group IS NOT NULL AND camp_id IS NULL AND rule_set_id IS NOT NULL", name: "sms_campaigns_type_fields"
    t.check_constraint "campaign_type::text = ANY (ARRAY['camp_notice'::character varying, 'call_up'::character varying]::text[])", name: "sms_campaigns_type_valid"
    t.check_constraint "status::text = ANY (ARRAY['draft'::character varying, 'approved'::character varying, 'sending'::character varying, 'completed'::character varying, 'cancelled'::character varying]::text[])", name: "sms_campaigns_status_valid"
    t.check_constraint "target_count >= 0", name: "sms_campaigns_target_count_valid"
  end

  create_table "public.sms_logs", force: :cascade do |t|
    t.bigint "sms_campaign_id", null: false
    t.bigint "donor_id", null: false
    t.string "status", default: "queued", null: false
    t.integer "attempts", default: 0, null: false
    t.datetime "last_attempt_at"
    t.string "response"
    t.datetime "responded_at"
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["donor_id"], name: "index_sms_logs_on_donor_id"
    t.index ["sms_campaign_id", "donor_id"], name: "index_sms_logs_on_sms_campaign_id_and_donor_id", unique: true
    t.check_constraint "attempts >= 0", name: "sms_logs_attempts_valid"
    t.check_constraint "response IS NULL OR (response::text = ANY (ARRAY['accepted'::character varying, 'declined'::character varying]::text[]))", name: "sms_logs_response_valid"
    t.check_constraint "status::text = ANY (ARRAY['queued'::character varying, 'delivered'::character varying, 'failed'::character varying, 'suppressed'::character varying, 'replied'::character varying]::text[])", name: "sms_logs_status_valid"
  end

  create_table "public.sponsors", force: :cascade do |t|
    t.bigint "user_id", null: false
    t.string "sponsor_type", null: false
    t.string "organisation_name"
    t.string "contact_person", null: false
    t.string "phone", null: false
    t.boolean "active", default: true, null: false
    t.datetime "created_at", null: false
    t.datetime "updated_at", null: false
    t.index ["user_id"], name: "index_sponsors_on_user_id", unique: true
    t.check_constraint "sponsor_type::text = 'person'::text OR organisation_name IS NOT NULL", name: "sponsors_organisation_needs_name"
    t.check_constraint "sponsor_type::text = ANY (ARRAY['person'::character varying, 'organisation'::character varying]::text[])", name: "sponsors_type_valid"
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
    t.text "bio"
    t.text "avatar"
    t.index ["email"], name: "index_users_on_email", unique: true
    t.index ["institution_id"], name: "index_users_on_institution_id"
    t.check_constraint "avatar IS NULL OR avatar ~~ 'data:image/%'::text AND char_length(avatar) <= 200000", name: "users_avatar_valid"
    t.check_constraint "bio IS NULL OR char_length(bio) <= 500", name: "users_bio_length"
    t.check_constraint "role::text = ANY (ARRAY['donor'::character varying, 'sponsor'::character varying, 'hospital_requester'::character varying, 'medical_officer'::character varying, 'technician'::character varying, 'camp_manager'::character varying, 'bank_manager'::character varying, 'admin'::character varying]::text[])", name: "users_role_valid"
  end

  add_foreign_key "public.appointments", "public.blood_camps", column: "camp_id"
  add_foreign_key "public.appointments", "public.donors"
  add_foreign_key "public.appointments", "public.institutions", column: "blood_bank_id"
  add_foreign_key "public.audit_events", "public.users", column: "actor_id"
  add_foreign_key "public.blood_camps", "public.institutions", column: "blood_bank_id"
  add_foreign_key "public.blood_camps", "public.users", column: "approved_by"
  add_foreign_key "public.blood_camps", "public.users", column: "managed_by"
  add_foreign_key "public.blood_issues", "public.blood_requests"
  add_foreign_key "public.blood_issues", "public.blood_units"
  add_foreign_key "public.blood_issues", "public.reservations"
  add_foreign_key "public.blood_issues", "public.users", column: "confirmed_by"
  add_foreign_key "public.blood_issues", "public.users", column: "initiated_by"
  add_foreign_key "public.blood_requests", "public.institutions", column: "blood_bank_id"
  add_foreign_key "public.blood_requests", "public.institutions", column: "hospital_id"
  add_foreign_key "public.blood_requests", "public.users", column: "requested_by"
  add_foreign_key "public.blood_units", "public.donations"
  add_foreign_key "public.blood_units", "public.institutions", column: "blood_bank_id"
  add_foreign_key "public.blood_units", "public.rule_sets"
  add_foreign_key "public.blood_units", "public.users", column: "created_by"
  add_foreign_key "public.blood_units", "public.users", column: "discarded_by"
  add_foreign_key "public.camp_sponsorships", "public.blood_camps", column: "camp_id"
  add_foreign_key "public.camp_sponsorships", "public.sponsors"
  add_foreign_key "public.camp_sponsorships", "public.users", column: "decided_by"
  add_foreign_key "public.donations", "public.appointments"
  add_foreign_key "public.donations", "public.blood_camps", column: "camp_id"
  add_foreign_key "public.donations", "public.donors"
  add_foreign_key "public.donations", "public.institutions", column: "blood_bank_id"
  add_foreign_key "public.donations", "public.users", column: "assessed_by"
  add_foreign_key "public.donations", "public.users", column: "collected_by"
  add_foreign_key "public.donor_deferrals", "public.donors"
  add_foreign_key "public.donor_deferrals", "public.users", column: "recorded_by"
  add_foreign_key "public.donors", "public.users"
  add_foreign_key "public.hospital_bank_links", "public.institutions", column: "blood_bank_id"
  add_foreign_key "public.hospital_bank_links", "public.institutions", column: "hospital_id"
  add_foreign_key "public.reservations", "public.blood_requests"
  add_foreign_key "public.reservations", "public.blood_units"
  add_foreign_key "public.reservations", "public.users", column: "released_by"
  add_foreign_key "public.reservations", "public.users", column: "reserved_by"
  add_foreign_key "public.rule_sets", "public.users", column: "activated_by"
  add_foreign_key "public.rule_sets", "public.users", column: "created_by"
  add_foreign_key "public.screening_events", "public.blood_units"
  add_foreign_key "public.screening_events", "public.users", column: "recorded_by"
  add_foreign_key "public.sms_campaigns", "public.blood_camps", column: "camp_id"
  add_foreign_key "public.sms_campaigns", "public.institutions", column: "blood_bank_id"
  add_foreign_key "public.sms_campaigns", "public.rule_sets"
  add_foreign_key "public.sms_campaigns", "public.users", column: "approved_by"
  add_foreign_key "public.sms_campaigns", "public.users", column: "created_by"
  add_foreign_key "public.sms_logs", "public.donors"
  add_foreign_key "public.sms_logs", "public.sms_campaigns"
  add_foreign_key "public.sponsors", "public.users"
  add_foreign_key "public.users", "public.institutions"

end
