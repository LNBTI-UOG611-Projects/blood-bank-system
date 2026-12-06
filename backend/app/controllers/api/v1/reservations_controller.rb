# FR-31/FR-33: release a still-valid unissued reservation with a reason.
module Api
  module V1
    class ReservationsController < ApplicationController
      def release
        allow!(:bank_manager, :technician)
        res = Reservation.find(params[:id])
        scoped!(res, res.blood_unit.blood_bank_id)
        Requests::ReleaseReservation.release!(reservation: res, actor: current_user, reason: params[:reason])
        render json: View.request(res.hospital_request.reload, staff: true)
      end
    end
  end
end
