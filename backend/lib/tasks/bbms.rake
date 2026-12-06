namespace :bbms do
  desc "Mark expired units and lapse reservations past their synthetic lifetime (run every minute via cron)"
  task sweep: :environment do
    result = Inventory::ExpirySweep.call
    puts result.to_json
  end

  desc "FR-44: verify that a restored database is consistent (run after script/restore.sh)"
  task verify_restore: :environment do
    checks = {
      "units" => BloodUnit.count,
      "requests" => HospitalRequest.count,
      "reservations" => Reservation.count,
      "audit_events" => AuditEvent.count,
      "reservations_without_unit" => Reservation.where.missing(:blood_unit).count,
      "active_reservation_on_non_reserved_unit" => Reservation.active.joins(:blood_unit).where.not(blood_units: { state: "Reserved" }).count,
      "requests_over_allocated" => HospitalRequest.all.count { |r| r.quantity_issued + r.active_reserved_quantity > r.quantity_requested },
      "issued_units_without_confirmed_issue" => BloodUnit.where(state: "Issued").where.not(id: Issue.where(state: "Confirmed").select(:blood_unit_id)).count
    }
    puts JSON.pretty_generate(checks)
    integrity = checks.except("units", "requests", "reservations", "audit_events")
    bad = integrity.select { |_k, v| v.positive? }
    abort("Restore verification FAILED: #{bad.keys.join(', ')}") if bad.any?
    puts "Restore verification passed."
  end
end
