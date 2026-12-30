module Api
  module V1
    module Technician
      class DonationsController < BaseController
        def index
          donations = Donation.for_bank(bank.id).includes(:donor).order(collected_at: :desc).limit(100)
          render json: { donations: donations.map(&:as_technician_json) }
        end

        def create
          donation, unit = TechnicianDonations::Create.call!(
            actor: current_user,
            donation_attributes: donation_params,
            unit_attributes: params[:blood_unit]&.permit(
              :unit_code, :blood_group, :component_type, :volume_ml,
              :collected_at, :expires_at, :storage_location
            ),
            ip: request.remote_ip
          )
          render json: {
            donation: donation.as_technician_json,
            blood_unit: unit&.as_technician_json
          }, status: :created
        end

        private

        def donation_params
          params.require(:donation).permit(
            :donor_id, :camp_id, :appointment_id, :collected_at, :weight_kg, :haemoglobin,
            :precheck_outcome, :volume_ml, :status
          )
        end
      end
    end
  end
end
