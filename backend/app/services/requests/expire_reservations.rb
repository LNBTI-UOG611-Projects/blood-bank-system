# FR-21 / AC-13: lapse reservations past their 30-minute synthetic lifetime.
module Requests
  class ExpireReservations
    def self.call(at: Time.current)
      count = 0
      Reservation.lapsed(at).find_each do |res|
        ReleaseReservation.release!(reservation: res, actor: nil, reason: "Reservation lifetime ended", state: "Expired")
        count += 1
      rescue Bbms::Conflict
        next # issued or released concurrently — the other outcome won
      end
      count
    end
  end
end
