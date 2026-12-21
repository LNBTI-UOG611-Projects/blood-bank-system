module Api
  module V1
    module HospitalRequester
      class StockController < BaseController
        def index
          component = params[:component_type].presence || "red_cells"
          unless BloodTypes::COMPONENTS.include?(component)
            raise ServiceError.new("Unknown component type", field: :component_type)
          end

          link = assigned_link(params[:blood_bank_id])
          counts = Inventory::Stock.counts(link.blood_bank_id)
          stock_updated_at = BloodUnit.available
                                      .for_bank(link.blood_bank_id)
                                      .where(component_type: component)
                                      .maximum(:updated_at)

          render json: {
            assigned_bank: link.blood_bank.as_api_json,
            component_type: component,
            updated_at: stock_updated_at || Time.current,
            counts: counts.map do |blood_group, components|
              {
                blood_group: blood_group,
                available_units: components.fetch(component)
              }
            end
          }
        end
      end
    end
  end
end
