# PRD §6 — Donor, Sponsor, Camp, Camp registration, Sponsorship offer, Deferral (Should).
class CreateDonorsCampsSponsors < ActiveRecord::Migration[8.1]
  def change
    create_table :donors do |t|
      t.references :user, foreign_key: true, index: { unique: true }
      t.references :home_bank, foreign_key: { to_table: :institutions }
      t.string  :display_name, null: false
      t.string  :blood_group
      t.string  :phone
      t.string  :email
      t.string  :district
      # FR-05 consent
      t.string  :communication_preference, null: false, default: "sms" # sms | none
      t.string  :consent_source
      t.datetime :consent_recorded_at
      t.boolean :do_not_contact, null: false, default: false
      t.boolean :callup_suppressed, null: false, default: false
      t.boolean :synthetic, null: false, default: true
      t.timestamps
    end
    add_check_constraint :donors, "blood_group IS NULL OR blood_group IN ('A+','A-','B+','B-','AB+','AB-','O+','O-')", name: "donors_blood_group_check"
    add_check_constraint :donors, "communication_preference IN ('sms','none')", name: "donors_pref_check"

    create_table :sponsors do |t|
      t.references :user, null: false, foreign_key: true, index: { unique: true }
      t.string  :kind, null: false, default: "organisation" # person | organisation
      t.string  :display_name, null: false
      t.string  :contact_phone
      t.string  :contact_email
      t.boolean :active, null: false, default: true
      t.boolean :synthetic, null: false, default: true
      t.timestamps
    end

    create_table :camps do |t|
      t.references :blood_bank, null: false, foreign_key: { to_table: :institutions }
      t.string  :name, null: false
      t.datetime :starts_at, null: false
      t.datetime :ends_at, null: false
      t.string  :location, null: false
      t.string  :organizer_contact
      t.integer :capacity
      t.string  :status, null: false, default: "Draft"
      t.text    :rejection_reason
      t.text    :cancellation_reason
      t.text    :outcome_notes
      t.integer :attended_count
      t.integer :units_collected
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.references :approved_by, foreign_key: { to_table: :users }
      t.datetime :approved_at
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_check_constraint :camps, "status IN ('Draft','PendingApproval','Published','Completed','Cancelled')", name: "camps_status_check"
    add_check_constraint :camps, "ends_at > starts_at", name: "camps_schedule_check"
    add_check_constraint :camps, "capacity IS NULL OR capacity > 0", name: "camps_capacity_check"

    create_table :camp_registrations do |t|
      t.references :camp, null: false, foreign_key: true
      t.references :donor, null: false, foreign_key: true
      t.string :status, null: false, default: "Registered" # Registered | Attended | NoShow | Cancelled
      t.datetime :attended_at
      t.timestamps
    end
    add_index :camp_registrations, [:camp_id, :donor_id], unique: true

    create_table :sponsorship_offers do |t|
      t.references :sponsor, null: false, foreign_key: true
      t.references :camp, null: false, foreign_key: true
      t.text    :description, null: false
      t.string  :quantity_detail
      t.string  :delivery_detail
      t.string  :status, null: false, default: "Proposed"
      t.text    :decision_reason
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_check_constraint :sponsorship_offers, "status IN ('Proposed','Accepted','Declined','Withdrawn','Fulfilled')", name: "offers_status_check"

    # Should (FR-23): coded deferrals; no clinical reason stored.
    create_table :deferrals do |t|
      t.references :donor, null: false, foreign_key: true
      t.string  :code, null: false
      t.date    :starts_on, null: false
      t.date    :ends_on
      t.references :recorded_by, null: false, foreign_key: { to_table: :users }
      t.timestamps
    end

    # Status history for camps, offers, requests, units, etc.
    create_table :state_transitions do |t|
      t.references :record, polymorphic: true, null: false
      t.string :from_state
      t.string :to_state, null: false
      t.references :actor, foreign_key: { to_table: :users }
      t.text :reason
      t.datetime :created_at, null: false
    end
  end
end
