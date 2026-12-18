module Api
  module V1
    module BankManager
      # FR-18: the manager READS the bank's inventory. Changing units is the Technician's job.
      class BloodUnitsController < BaseController
        # GET /api/v1/bank_manager/blood_units?blood_group=O-&component_type=red_cells&status=available&expiring=1&q=CBB&page=1
        #   status=available uses the ONE availability rule (also hides units that expired a minute ago)
        def index
          units = BloodUnit.for_bank(bank.id)
          units = params[:status] == "available" ? units.available : units.where(status: params[:status]) if BloodUnit::STATUSES.include?(params[:status])
          units = units.where(blood_group: params[:blood_group]) if BloodTypes::GROUPS.include?(params[:blood_group])
          units = units.where(component_type: params[:component_type]) if BloodTypes::COMPONENTS.include?(params[:component_type])
          if params[:expiring] == "1"
            rules = RuleSet.active_set # no active rule set = no warning window (fail closed): show nothing
            units = rules ? units.expiring_within(rules.expiry_warning_days) : units.none
          end
          units = units.where("unit_code ILIKE ?", "%#{BloodUnit.sanitize_sql_like(params[:q])}%") if params[:q].present?

          rows, meta = paged(units.fefo)
          render json: { blood_units: rows.map { |u| unit_json(u) }, meta: meta }
        end

        private

        def unit_json(unit)
          unit.slice(:id, :unit_code, :blood_group, :component_type, :volume_ml, :collected_at, :expires_at,
                     :storage_location, :screening_status, :status, :rule_set_id)
              .merge(available: unit.available_now?)
        end
      end
    end
  end
end
