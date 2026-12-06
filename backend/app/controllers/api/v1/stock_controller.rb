# FR-18: staff see full stock + warnings; hospitals see aggregate counts for an
# assigned bank only.
module Api
  module V1
    class StockController < ApplicationController
      def show
        if current_user.hospital_requester?
          bank_id = params.require(:blood_bank_id).to_i
          unless ServiceLink.active.exists?(hospital_id: current_user.hospital_id, blood_bank_id: bank_id)
            raise ActiveRecord::RecordNotFound
          end
          return render(json: Inventory::Stock.new(blood_bank_id: bank_id).aggregate_for_hospital)
        end

        allow!(:technician, :bank_manager, :medical_officer)
        stock = Inventory::Stock.new(blood_bank_id: current_user.blood_bank_id)
        render json: stock.summary.merge(near_expiry: stock.near_expiry.map { |u| View.unit(u) })
      end

      # Banks this hospital may request from.
      def banks
        allow!(:hospital_requester)
        banks = Institution.joins(:served_links).merge(ServiceLink.active).where(service_links: { hospital_id: current_user.hospital_id })
        render json: banks.map { |b| b.slice(:id, :name) }
      end
    end
  end
end
