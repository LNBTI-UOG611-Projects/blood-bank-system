# Shared database schema v1 — every remaining table from "BBDMS Database Schema v1" (the PDF is the contract).
#
# Already created by earlier migrations (do NOT create them again):
#   institutions, users, audit_events, hospital_bank_links (Amanda)
#   blood_camps (20261213160000), donors (20261214000000) (Nayanajith — the same files are on every branch)
#
# Team rule: never edit this file after it is merged. To change a table, add a NEW migration in your
# branch and tell the team. Table and column names here are the names your code must use.
class CreateSharedSchemaV1 < ActiveRecord::Migration[8.1]
  BLOOD_GROUPS = "'A+','A-','B+','B-','AB+','AB-','O+','O-'".freeze
  COMPONENTS = "'whole_blood','red_cells','plasma','platelets'".freeze

  def change
    # ---------------------------------------------------------------- 5. rule_sets (Admin, FR-45)
    create_table :rule_sets do |t|
      t.integer  :version,      null: false
      t.string   :label,        null: false
      t.jsonb    :settings,     null: false, default: {}
      t.string   :status,       null: false, default: "draft"
      t.bigint   :created_by,   null: false
      t.bigint   :activated_by
      t.datetime :activated_at
      t.timestamps
    end
    add_index :rule_sets, :version, unique: true
    add_index :rule_sets, :status, unique: true, where: "status = 'active'", name: "index_rule_sets_one_active"
    add_check_constraint :rule_sets, "status IN ('draft','active','retired')", name: "rule_sets_status_valid"
    add_foreign_key :rule_sets, :users, column: :created_by
    add_foreign_key :rule_sets, :users, column: :activated_by
    enable_rls :rule_sets

    # ---------------------------------------------------------------- 7. sponsors
    create_table :sponsors do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.string  :sponsor_type,      null: false
      t.string  :organisation_name
      t.string  :contact_person,    null: false
      t.string  :phone,             null: false
      t.boolean :active,            null: false, default: true
      t.timestamps
    end
    add_check_constraint :sponsors, "sponsor_type IN ('person','organisation')", name: "sponsors_type_valid"
    add_check_constraint :sponsors, "sponsor_type = 'person' OR organisation_name IS NOT NULL",
                         name: "sponsors_organisation_needs_name"
    enable_rls :sponsors

    # ---------------------------------------------------------------- 14. donor_deferrals (Should)
    create_table :donor_deferrals do |t|
      t.references :donor, null: false, foreign_key: true, index: false
      t.bigint :recorded_by,   null: false
      t.string :category_code, null: false
      t.date   :start_date,    null: false
      t.date   :end_date
      t.timestamps
    end
    add_index :donor_deferrals, [:donor_id, :end_date]
    add_foreign_key :donor_deferrals, :users, column: :recorded_by
    add_check_constraint :donor_deferrals, "end_date IS NULL OR end_date >= start_date", name: "donor_deferrals_dates_valid"
    enable_rls :donor_deferrals

    # ---------------------------------------------------------------- 9. appointments
    create_table :appointments do |t|
      t.references :donor,      null: false, foreign_key: true
      t.references :blood_bank, foreign_key: { to_table: :institutions }
      t.references :camp,       foreign_key: { to_table: :blood_camps }
      t.datetime :scheduled_at, null: false
      t.string   :status,       null: false, default: "booked"
      t.timestamps
    end
    add_check_constraint :appointments, "num_nonnulls(blood_bank_id, camp_id) = 1", name: "appointments_bank_or_camp"
    add_check_constraint :appointments, "status IN ('booked','attended','cancelled','no_show')", name: "appointments_status_valid"
    add_index :appointments, [:donor_id, :camp_id], unique: true,
              where: "camp_id IS NOT NULL AND status <> 'cancelled'", name: "index_appointments_one_per_camp"
    enable_rls :appointments

    # ---------------------------------------------------------------- 10. camp_sponsorships (no money columns, AC-07)
    create_table :camp_sponsorships do |t|
      t.references :camp,    null: false, foreign_key: { to_table: :blood_camps }
      t.references :sponsor, null: false, foreign_key: true
      t.string   :support_type,    null: false
      t.text     :description,     null: false
      t.string   :quantity_detail
      t.date     :delivery_date
      t.string   :status,          null: false, default: "proposed"
      t.bigint   :decided_by
      t.datetime :decided_at
      t.timestamps
    end
    add_foreign_key :camp_sponsorships, :users, column: :decided_by
    add_check_constraint :camp_sponsorships, "support_type IN ('publicity','refreshments','venue','transport','other')",
                         name: "camp_sponsorships_support_type_valid"
    add_check_constraint :camp_sponsorships, "status IN ('proposed','accepted','declined','withdrawn','fulfilled')",
                         name: "camp_sponsorships_status_valid"
    enable_rls :camp_sponsorships

    # ---------------------------------------------------------------- 11. donations
    create_table :donations do |t|
      t.references :donor,       null: false, foreign_key: true, index: false
      t.references :blood_bank,  null: false, foreign_key: { to_table: :institutions }, index: false
      t.references :camp,        foreign_key: { to_table: :blood_camps }
      t.references :appointment, foreign_key: true, index: { unique: true }
      t.bigint   :assessed_by
      t.bigint   :collected_by,     null: false
      t.datetime :collected_at,     null: false
      t.decimal  :weight_kg,        precision: 5, scale: 1
      t.decimal  :haemoglobin,      precision: 4, scale: 1
      t.string   :precheck_outcome, null: false
      t.integer  :volume_ml
      t.string   :status,           null: false, default: "completed"
      t.timestamps
    end
    add_index :donations, [:blood_bank_id, :collected_at]
    add_index :donations, [:donor_id, :collected_at]
    add_foreign_key :donations, :users, column: :assessed_by
    add_foreign_key :donations, :users, column: :collected_by
    add_check_constraint :donations, "weight_kg IS NULL OR weight_kg > 0", name: "donations_weight_positive"
    add_check_constraint :donations, "haemoglobin IS NULL OR haemoglobin > 0", name: "donations_haemoglobin_positive"
    add_check_constraint :donations, "volume_ml IS NULL OR volume_ml > 0", name: "donations_volume_positive"
    add_check_constraint :donations, "precheck_outcome IN ('passed','deferred')", name: "donations_precheck_valid"
    add_check_constraint :donations, "status IN ('completed','incomplete')", name: "donations_status_valid"
    enable_rls :donations

    # ---------------------------------------------------------------- 12. blood_units
    create_table :blood_units do |t|
      t.string     :unit_code,        null: false
      t.references :donation,         null: false, foreign_key: true
      t.references :blood_bank,       null: false, foreign_key: { to_table: :institutions }, index: false
      t.string     :blood_group,      null: false
      t.string     :component_type,   null: false
      t.integer    :volume_ml,        null: false
      t.datetime   :collected_at,     null: false
      t.datetime   :expires_at,       null: false
      t.string     :storage_location
      t.string     :screening_status, null: false, default: "pending"
      t.string     :status,           null: false, default: "pending_screening"
      t.references :rule_set,         null: false, foreign_key: true
      t.bigint     :created_by,       null: false
      t.text       :discard_reason
      t.bigint     :discarded_by
      t.datetime   :discarded_at
      t.integer    :lock_version,     null: false, default: 0
      t.timestamps
    end
    add_index :blood_units, :unit_code, unique: true
    add_index :blood_units, [:blood_bank_id, :status, :blood_group, :component_type], name: "index_blood_units_stock"
    add_index :blood_units, :expires_at
    add_foreign_key :blood_units, :users, column: :created_by
    add_foreign_key :blood_units, :users, column: :discarded_by
    add_check_constraint :blood_units, "blood_group IN (#{BLOOD_GROUPS})", name: "blood_units_blood_group_valid"
    add_check_constraint :blood_units, "component_type IN (#{COMPONENTS})", name: "blood_units_component_valid"
    add_check_constraint :blood_units, "volume_ml > 0", name: "blood_units_volume_positive"
    add_check_constraint :blood_units, "expires_at > collected_at", name: "blood_units_expiry_after_collection"
    add_check_constraint :blood_units, "screening_status IN ('pending','passed','failed')", name: "blood_units_screening_valid"
    add_check_constraint :blood_units,
                         "status IN ('pending_screening','available','reserved','issued','discarded','expired','quarantined')",
                         name: "blood_units_status_valid"
    add_check_constraint :blood_units, "status <> 'available' OR screening_status = 'passed'",
                         name: "blood_units_available_needs_passed"
    add_check_constraint :blood_units,
                         "status <> 'discarded' OR (discard_reason IS NOT NULL AND discarded_at IS NOT NULL)",
                         name: "blood_units_discard_needs_reason"
    enable_rls :blood_units

    # ---------------------------------------------------------------- 13. screening_events (append-only history)
    create_table :screening_events do |t|
      t.references :blood_unit, null: false, foreign_key: true, index: false
      t.string   :status,            null: false
      t.string   :source_reference,  null: false
      t.text     :correction_reason
      t.bigint   :recorded_by,       null: false
      t.datetime :recorded_at,       null: false
      t.datetime :created_at,        null: false
    end
    add_index :screening_events, [:blood_unit_id, :recorded_at]
    add_foreign_key :screening_events, :users, column: :recorded_by
    add_check_constraint :screening_events, "status IN ('pending','passed','failed')", name: "screening_events_status_valid"
    enable_rls :screening_events

    # ---------------------------------------------------------------- 15. blood_requests (NO patient identity, FR-04)
    create_table :blood_requests do |t|
      t.references :hospital,   null: false, foreign_key: { to_table: :institutions }
      t.references :blood_bank, null: false, foreign_key: { to_table: :institutions }, index: false
      t.bigint   :requested_by,        null: false
      t.string   :ward
      t.string   :reference_code
      t.string   :blood_group,         null: false
      t.string   :component_type,      null: false
      t.integer  :quantity_requested,  null: false
      t.integer  :quantity_reserved,   null: false, default: 0
      t.integer  :quantity_issued,     null: false, default: 0
      t.string   :urgency,             null: false
      t.datetime :tier_entered_at,     null: false
      t.datetime :needed_by
      t.string   :status,              null: false, default: "submitted"
      t.text     :note
      t.text     :rejection_reason
      t.text     :cancellation_reason
      t.timestamps
    end
    add_index :blood_requests, [:blood_bank_id, :status, :urgency, :tier_entered_at, :id], name: "index_blood_requests_queue"
    add_foreign_key :blood_requests, :users, column: :requested_by
    add_check_constraint :blood_requests, "blood_group IN (#{BLOOD_GROUPS})", name: "blood_requests_blood_group_valid"
    add_check_constraint :blood_requests, "component_type IN (#{COMPONENTS})", name: "blood_requests_component_valid"
    add_check_constraint :blood_requests, "quantity_requested > 0", name: "blood_requests_quantity_positive"
    add_check_constraint :blood_requests, "quantity_reserved >= 0 AND quantity_issued >= 0",
                         name: "blood_requests_counters_not_negative"
    add_check_constraint :blood_requests, "quantity_reserved + quantity_issued <= quantity_requested",
                         name: "blood_requests_quantity_invariant"
    add_check_constraint :blood_requests, "urgency IN ('high','standard')", name: "blood_requests_urgency_valid"
    add_check_constraint :blood_requests,
                         "status IN ('submitted','under_review','waiting_for_stock','partially_reserved','reserved'," \
                         "'partially_issued','fulfilled','rejected','cancellation_requested','cancelled'," \
                         "'closed_partially_fulfilled')",
                         name: "blood_requests_status_valid"
    enable_rls :blood_requests

    # ---------------------------------------------------------------- 16. reservations (30-minute hold)
    create_table :reservations do |t|
      t.references :blood_request, null: false, foreign_key: true
      t.references :blood_unit,    null: false, foreign_key: true
      t.bigint   :reserved_by,    null: false
      t.datetime :reserved_at,    null: false
      t.datetime :expires_at,     null: false
      t.string   :status,         null: false, default: "active"
      t.bigint   :released_by
      t.text     :release_reason
      t.datetime :released_at
      t.timestamps
    end
    add_index :reservations, :blood_unit_id, unique: true, where: "status = 'active'", name: "index_reservations_one_active_per_unit"
    add_foreign_key :reservations, :users, column: :reserved_by
    add_foreign_key :reservations, :users, column: :released_by
    add_check_constraint :reservations, "expires_at > reserved_at", name: "reservations_expiry_after_start"
    add_check_constraint :reservations, "status IN ('active','issued','cancelled','expired')", name: "reservations_status_valid"
    add_check_constraint :reservations, "status <> 'cancelled' OR release_reason IS NOT NULL",
                         name: "reservations_cancel_needs_reason"
    enable_rls :reservations

    # ---------------------------------------------------------------- 17. blood_issues (two different technicians)
    create_table :blood_issues do |t|
      t.references :blood_request, null: false, foreign_key: true
      t.references :blood_unit,    null: false, foreign_key: true, index: false
      t.references :reservation,   null: false, foreign_key: true, index: false
      t.bigint   :initiated_by, null: false
      t.datetime :initiated_at, null: false
      t.bigint   :confirmed_by
      t.datetime :confirmed_at
      t.string   :status,       null: false, default: "initiated"
      t.string   :outcome
      t.timestamps
    end
    add_index :blood_issues, :blood_unit_id, unique: true, where: "status <> 'cancelled'", name: "index_blood_issues_one_per_unit"
    add_index :blood_issues, :reservation_id, unique: true, where: "status <> 'cancelled'", name: "index_blood_issues_one_per_reservation"
    add_foreign_key :blood_issues, :users, column: :initiated_by
    add_foreign_key :blood_issues, :users, column: :confirmed_by
    add_check_constraint :blood_issues, "status IN ('initiated','confirmed','cancelled')", name: "blood_issues_status_valid"
    add_check_constraint :blood_issues, "confirmed_by IS NULL OR confirmed_by <> initiated_by", name: "blood_issues_two_people"
    enable_rls :blood_issues

    # ---------------------------------------------------------------- 18. sms_campaigns (simulated only)
    create_table :sms_campaigns do |t|
      t.references :blood_bank, null: false, foreign_key: { to_table: :institutions }
      t.string     :campaign_type,    null: false
      t.references :camp,             foreign_key: { to_table: :blood_camps }
      t.string     :blood_group
      t.string     :district
      t.references :rule_set,         foreign_key: true
      t.text       :message_template, null: false
      t.integer    :target_count,     null: false, default: 0
      t.string     :status,           null: false, default: "draft"
      t.bigint     :created_by,       null: false
      t.bigint     :approved_by
      t.datetime   :approved_at
      t.timestamps
    end
    add_foreign_key :sms_campaigns, :users, column: :created_by
    add_foreign_key :sms_campaigns, :users, column: :approved_by
    add_check_constraint :sms_campaigns, "campaign_type IN ('camp_notice','call_up')", name: "sms_campaigns_type_valid"
    add_check_constraint :sms_campaigns, "blood_group IS NULL OR blood_group IN (#{BLOOD_GROUPS})",
                         name: "sms_campaigns_blood_group_valid"
    add_check_constraint :sms_campaigns, "target_count >= 0", name: "sms_campaigns_target_count_valid"
    add_check_constraint :sms_campaigns, "status IN ('draft','approved','sending','completed','cancelled')",
                         name: "sms_campaigns_status_valid"
    add_check_constraint :sms_campaigns,
                         "(campaign_type = 'camp_notice' AND camp_id IS NOT NULL AND blood_group IS NULL) OR " \
                         "(campaign_type = 'call_up' AND blood_group IS NOT NULL AND camp_id IS NULL AND rule_set_id IS NOT NULL)",
                         name: "sms_campaigns_type_fields"
    enable_rls :sms_campaigns

    # ---------------------------------------------------------------- 19. sms_logs (one row per campaign + donor)
    create_table :sms_logs do |t|
      t.references :sms_campaign, null: false, foreign_key: true, index: false
      t.references :donor,        null: false, foreign_key: true
      t.string   :status,          null: false, default: "queued"
      t.integer  :attempts,        null: false, default: 0
      t.datetime :last_attempt_at
      t.string   :response
      t.datetime :responded_at
      t.timestamps
    end
    add_index :sms_logs, [:sms_campaign_id, :donor_id], unique: true
    add_check_constraint :sms_logs, "status IN ('queued','delivered','failed','suppressed','replied')", name: "sms_logs_status_valid"
    add_check_constraint :sms_logs, "attempts >= 0", name: "sms_logs_attempts_valid"
    add_check_constraint :sms_logs, "response IS NULL OR response IN ('accepted','declined')", name: "sms_logs_response_valid"
    enable_rls :sms_logs
  end

  private

  # AD-11: hide every table from Supabase's public Data API
  def enable_rls(table)
    reversible do |dir|
      dir.up   { execute "ALTER TABLE #{table} ENABLE ROW LEVEL SECURITY" }
      dir.down { execute "ALTER TABLE #{table} DISABLE ROW LEVEL SECURITY" }
    end
  end
end
