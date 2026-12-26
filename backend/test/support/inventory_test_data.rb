# Small builders for inventory tests (donations, units, requests, reservations).
# Kept out of fixtures on purpose: teammates own those tables' fixtures, so tests here make their own rows.
module InventoryTestData
  def rules = rule_sets(:active)
  def colombo_bank = institutions(:colombo_bank)
  def kandy_bank = institutions(:kandy_bank)

  def tech_for(bank) = bank == kandy_bank ? users(:kandy_technician) : users(:technician)

  def make_donor
    @donor_seq = (@donor_seq || 0) + 1
    Donor.create!(full_name: "Test donor #{@donor_seq}", date_of_birth: "1990-01-01", sex: "male",
                  phone: format("071000%04d", @donor_seq), district: "Colombo")
  end

  def make_unit(bank: colombo_bank, group: "O+", component: "red_cells", status: "available", screening: "passed",
                expires_at: 10.days.from_now, collected_at: 2.days.ago)
    @unit_seq = (@unit_seq || 0) + 1
    tech = tech_for(bank)
    donation = Donation.create!(donor: make_donor, blood_bank: bank, collected_by: tech.id,
                                collected_at: collected_at, precheck_outcome: "passed")
    BloodUnit.create!(unit_code: "T-#{bank.id}-#{@unit_seq}", donation: donation, blood_bank: bank,
                      blood_group: group, component_type: component, volume_ml: 280,
                      collected_at: collected_at, expires_at: expires_at, screening_status: screening,
                      status: status, rule_set: rules, created_by: tech.id)
  end

  def make_request(bank: colombo_bank, urgency: "standard", minutes_ago: 10, status: "submitted", qty: 2,
                   group: "O+", component: "red_cells")
    hospital = bank == kandy_bank ? institutions(:kandy_hospital) : institutions(:colombo_hospital)
    HospitalBankLink.find_or_create_by!(hospital: hospital, blood_bank: bank)
    BloodRequest.create!(hospital: hospital, blood_bank: bank, requested_by: users(:requester).id,
                         blood_group: group, component_type: component, quantity_requested: qty,
                         urgency: urgency, status: status, tier_entered_at: minutes_ago.minutes.ago)
  end

  # Reserves `unit` for `request` the way the Technician feature will (unit → reserved, counter + 1)
  def make_reservation(request, unit, minutes_ago: 5)
    unit.update!(status: "reserved")
    request.update!(quantity_reserved: request.quantity_reserved + 1)
    request.update!(status: request.allocation_status) unless request.status == "cancellation_requested"
    Reservation.create!(blood_request: request, blood_unit: unit, reserved_by: tech_for(unit.blood_bank).id,
                        reserved_at: minutes_ago.minutes.ago, expires_at: (30 - minutes_ago).minutes.from_now)
  end
end
