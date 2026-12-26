module Api
  module V1
    module Technician
      class BloodUnitsController < BaseController
        def index
          Reservations::Expire.call!(bank_id: bank.id, actor: current_user)
          units = scoped_units.includes(:donation).order(expires_at: :asc, id: :asc)
          units = units.where(status: params[:status]) if BloodUnit::STATUSES.include?(params[:status])
          units = units.where(component_type: params[:component_type]) if BloodTypes::COMPONENTS.include?(params[:component_type])
          units = units.where(blood_group: params[:blood_group]) if BloodTypes::GROUPS.include?(params[:blood_group])
          units = units.where("unit_code ILIKE ?", "%#{ActiveRecord::Base.sanitize_sql_like(params[:query])}%") if params[:query].present?
          render json: { blood_units: units.limit(200).map(&:as_technician_json) }
        end

        def show
          unit = scoped_units.includes(:screening_events, :donation).find(params[:id])
          render json: {
            blood_unit: unit.as_technician_json,
            screening_events: unit.screening_events.order(recorded_at: :desc).map do |event|
              {
                id: event.id,
                status: event.status,
                source_reference: event.source_reference,
                correction_reason: event.correction_reason,
                recorded_at: event.recorded_at
              }
            end
          }
        end

        def create
          unit = Inventory::RegisterUnit.call!(actor: current_user, attributes: unit_params, ip: request.remote_ip)
          render json: { blood_unit: unit.as_technician_json }, status: :created
        end

        def screening
          unit = Inventory::RecordScreening.call!(
            actor: current_user,
            unit: scoped_units.find(params[:id]),
            attributes: screening_params,
            ip: request.remote_ip
          )
          render json: { blood_unit: unit.as_technician_json }
        end

        def discard
          unit = Inventory::Discard.call!(
            actor: current_user,
            unit: scoped_units.find(params[:id]),
            reason: params[:reason],
            ip: request.remote_ip
          )
          render json: { blood_unit: unit.as_technician_json }
        end

        private

        def unit_params
          params.require(:blood_unit).permit(
            :unit_code, :donation_id, :blood_group, :component_type,
            :volume_ml, :collected_at, :expires_at, :storage_location
          )
        end

        def screening_params
          params.require(:screening).permit(:status, :source_reference, :correction_reason)
        end
      end
    end
  end
end
