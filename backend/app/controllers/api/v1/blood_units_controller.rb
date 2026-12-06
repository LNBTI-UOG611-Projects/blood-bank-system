# FR-15–FR-22. Bank staff only; hospitals never see unit IDs.
module Api
  module V1
    class BloodUnitsController < ApplicationController
      before_action -> { allow!(:technician, :bank_manager) }

      def index
        units = BloodUnit.where(blood_bank_id: current_user.blood_bank_id).includes(:screening_event, :rule_set)
        units = units.where(state: params[:state]) if params[:state].present?
        units = units.where(blood_group: params[:blood_group]) if params[:blood_group].present?
        units = units.where(component: params[:component]) if params[:component].present?
        units = params[:available] == "true" ? units.available.fefo : units.order(created_at: :desc)
        render json: units.limit(500).map { |u| View.unit(u) }
      end

      def show
        unit = scoped_unit
        render json: View.unit(unit).merge(history: View.transitions(unit))
      end

      def create
        allow!(:technician)
        donation = Donation.find(params.require(:unit)[:donation_id])
        scoped!(donation, donation.blood_bank_id)
        attrs = params.require(:unit).permit(:unit_code, :blood_group, :component, :volume_ml, :location).to_h.symbolize_keys
        unit = Inventory::RegisterUnit.call(donation: donation, actor: current_user, attrs: attrs)
        render json: View.unit(unit.reload), status: :created
      end

      def discard
        allow!(:technician)
        render json: View.unit(Inventory::Discard.call(unit: scoped_unit, actor: current_user, reason: params[:reason]))
      end

      def quarantine
        render json: View.unit(Inventory::Quarantine.call(unit: scoped_unit, actor: current_user, reason: params[:reason]))
      end

      def revalidate
        allow!(:technician)
        render json: View.unit(Inventory::Revalidate.call(unit: scoped_unit, actor: current_user, reason: params[:reason]))
      end

      private

      def scoped_unit
        unit = BloodUnit.find(params[:id])
        scoped!(unit, unit.blood_bank_id)
      end
    end
  end
end
