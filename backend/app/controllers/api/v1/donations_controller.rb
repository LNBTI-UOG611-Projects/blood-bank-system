# FR-13/FR-14: technicians record donations and supplied screening status.
module Api
  module V1
    class DonationsController < ApplicationController
      before_action -> { allow!(:technician, :bank_manager) }

      def index
        donations = Donation.where(blood_bank_id: current_user.blood_bank_id)
                            .includes(:donor, :camp, :blood_units, :screening_events).order(collected_at: :desc).limit(100)
        render json: donations.map { |d| View.donation(d) }
      end

      def create
        allow!(:technician)
        p = params.require(:donation).permit(:donor_id, :camp_id, :collected_at)
        donor = Donor.find(p[:donor_id])
        scoped!(donor, donor.home_bank_id)
        donation = ApplicationRecord.transaction do
          d = Donation.create!(p.merge(blood_bank_id: current_user.blood_bank_id, recorded_by: current_user,
                                       collected_at: p[:collected_at].presence || Time.current))
          d.screening_events.create!(status: "Pending", scenario_reference: "awaiting supplied status",
                                     recorded_by: current_user, recorded_at: Time.current)
          Audit.record!(action: "donation.recorded", record: d)
          d
        end
        render json: View.donation(donation), status: :created
      end

      def screening
        allow!(:technician)
        donation = Donation.find(params[:id])
        scoped!(donation, donation.blood_bank_id)
        Inventory::RecordScreening.call(
          donation: donation, actor: current_user, status: params.require(:status),
          scenario_reference: params.require(:scenario_reference), correction_reason: params[:correction_reason]
        )
        render json: View.donation(donation.reload)
      end
    end
  end
end
