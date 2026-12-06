# PRD §6 — Hospital request, Reservation, Issue/outcome. Rules: PRD §5.3.
class CreateRequestsReservationsIssues < ActiveRecord::Migration[8.1]
  def change
    create_table :hospital_requests do |t|
      t.references :hospital, null: false, foreign_key: { to_table: :institutions }
      t.references :blood_bank, null: false, foreign_key: { to_table: :institutions }
      t.references :requester, null: false, foreign_key: { to_table: :users }
      t.string  :blood_group, null: false
      t.string  :component, null: false
      t.integer :quantity_requested, null: false
      t.integer :quantity_issued, null: false, default: 0
      t.string  :urgency, null: false
      t.string  :state, null: false, default: "Submitted"
      t.datetime :submitted_at, null: false
      t.datetime :tier_entered_at, null: false
      t.string  :reference_code # hospital-internal, non-identifying
      t.text    :note
      t.text    :decision_reason
      t.string  :idempotency_key
      t.integer :lock_version, null: false, default: 0
      t.timestamps
    end
    add_index :hospital_requests, [:requester_id, :idempotency_key], unique: true, where: "idempotency_key IS NOT NULL"
    add_index :hospital_requests, [:blood_bank_id, :urgency, :tier_entered_at, :id], name: "index_requests_queue"
    add_check_constraint :hospital_requests, "quantity_requested > 0", name: "requests_qty_positive"
    add_check_constraint :hospital_requests, "quantity_issued >= 0 AND quantity_issued <= quantity_requested", name: "requests_issued_bounds"
    add_check_constraint :hospital_requests, "urgency IN ('High','Standard')", name: "requests_urgency_check"
    add_check_constraint :hospital_requests,
      "state IN ('Submitted','UnderReview','WaitingForStock','PartiallyReserved','Reserved','PartiallyIssued','Fulfilled','Rejected','CancellationRequested','Cancelled','ClosedPartiallyFulfilled')",
      name: "requests_state_check"

    create_table :reservations do |t|
      t.references :hospital_request, null: false, foreign_key: true
      t.references :blood_unit, null: false, foreign_key: true
      t.string  :state, null: false, default: "Active" # Active | Issued | Cancelled | Expired
      t.datetime :expires_at, null: false
      t.references :created_by, null: false, foreign_key: { to_table: :users }
      t.references :released_by, foreign_key: { to_table: :users }
      t.text :release_reason
      t.timestamps
    end
    # FR-20: a unit has at most one active reservation — enforced by the database.
    add_index :reservations, :blood_unit_id, unique: true, where: "state = 'Active'", name: "index_reservations_one_active_per_unit"
    add_check_constraint :reservations, "state IN ('Active','Issued','Cancelled','Expired')", name: "reservations_state_check"

    create_table :issues do |t|
      t.references :hospital_request, null: false, foreign_key: true
      t.references :blood_unit, null: false, foreign_key: true
      t.references :reservation, null: false, foreign_key: true
      t.references :initiated_by, null: false, foreign_key: { to_table: :users }
      t.references :confirmed_by, foreign_key: { to_table: :users }
      t.string :state, null: false, default: "PendingConfirmation" # PendingConfirmation | Confirmed | Abandoned
      t.datetime :confirmed_at
      t.timestamps
    end
    add_index :issues, :reservation_id, unique: true, where: "state <> 'Abandoned'", name: "index_issues_one_live_per_reservation"
    add_check_constraint :issues, "confirmed_by_id IS NULL OR confirmed_by_id <> initiated_by_id", name: "issues_two_person_check"
    add_check_constraint :issues, "state IN ('PendingConfirmation','Confirmed','Abandoned')", name: "issues_state_check"
  end
end
