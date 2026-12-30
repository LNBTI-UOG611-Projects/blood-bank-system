# Synthetic DEMO camps for the Medical Officer screens (camp approval), in the REAL blood_camps table.
# Every demo camp's name starts with "Demo camp", so `rails demo:clear` removes only these.
# The Camp manager's own screens (Nayanajith) create real camps the same way: status draft → pending_approval.
module DemoData
  module MedicalOfficer
    PREFIX = "Demo camp".freeze

    # days: from today; returned: rejected by the officer earlier (back to draft with a reason)
    CAMPS = [
      { place: "Maradana Community Hall",   district: "Colombo", days: 3,  status: "pending_approval", expected: 80,  capacity: 100 },
      { place: "Dehiwala Temple Hall",      district: "Colombo", days: 6,  status: "pending_approval", expected: 60,  capacity: 75 },
      { place: "Nugegoda Town Hall",        district: "Colombo", days: 11, status: "pending_approval", expected: 120, capacity: 150 },
      { place: "Borella Junior School",     district: "Colombo", days: 2,  status: "published",        expected: 70,  capacity: 90 },
      { place: "Wellawatte Community Centre", district: "Colombo", days: 15, status: "published",      expected: 90,  capacity: 110 },
      { place: "Kotte Public Library",      district: "Colombo", days: 9,  status: "draft",            expected: 40,  capacity: 50,
        rejection_reason: "Venue has no space for a 6-hour cold chain. Please choose another hall. (demo)" }
    ].freeze

    module_function

    def seed!(out: $stdout)
      bank = Institution.find_by(name: "Colombo Blood Bank (synthetic)")
      manager = User.find_by(email: "campmanager@bbms.test")
      officer = User.find_by(email: "officer@bbms.test")
      raise "Demo camps need the seed accounts. Run: rails db:seed" unless bank && manager && officer

      day = Time.zone.now.beginning_of_day
      BloodCamp.transaction do
        clear!(out: nil)
        CAMPS.each_with_index do |c, i|
          starts = day + c[:days].days + 9.hours
          attrs = { blood_bank: bank, managed_by: manager.id, name: "#{PREFIX} – #{c[:place]}", venue: c[:place],
                    district: c[:district], starts_at: starts, ends_at: starts + 6.hours, status: c[:status],
                    expected_donors: c[:expected], capacity: c[:capacity], organiser_name: "Synthetic Organiser #{i + 1}",
                    organiser_phone: format("0770000%03d", i + 1), rejection_reason: c[:rejection_reason] }
          attrs.merge!(approved_by: officer.id, approved_at: Time.current - 1.day) if c[:status] == "published"
          BloodCamp.create!(attrs)
        end
      end
      out&.puts "Demo camps added: #{CAMPS.size} (#{CAMPS.count { |c| c[:status] == 'pending_approval' }} waiting for approval)."
    end

    # Also removes what people added to the demo camps (bookings, sponsor offers, SMS notices), because
    # those rows point at the camp. A real donor's donation at a demo camp is kept, without the camp.
    def clear!(out: $stdout)
      count = 0
      BloodCamp.transaction do
        camp_ids = BloodCamp.where("name LIKE ?", "#{PREFIX}%").pluck(:id)
        notices = SmsCampaign.where(camp_id: camp_ids)
        SmsLog.where(sms_campaign_id: notices.select(:id)).delete_all
        notices.delete_all
        CampSponsorship.where(camp_id: camp_ids).delete_all
        Donation.where(camp_id: camp_ids).update_all(camp_id: nil, appointment_id: nil)
        Appointment.where(camp_id: camp_ids).delete_all
        count = BloodCamp.where(id: camp_ids).delete_all
      end
      out&.puts "Demo camps removed: #{count}."
      count
    end
  end
end
