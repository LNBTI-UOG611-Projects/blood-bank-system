# FR-02: master data for blood banks, hospitals and service relationships.
module Api
  module V1
    module Admin
      class InstitutionsController < BaseController
        def index
          render json: Institution.order(:kind, :name).map { |i|
            View.institution(i).merge(
              served_hospital_ids: i.served_links.active.pluck(:hospital_id),
              serving_bank_ids: i.serving_links.active.pluck(:blood_bank_id)
            )
          }
        end

        def create
          inst = ApplicationRecord.transaction do
            i = Institution.create!(params.require(:institution).permit(:kind, :name, :district))
            Audit.record!(action: "institution.created", record: i)
            i
          end
          render json: View.institution(inst), status: :created
        end

        def update
          inst = Institution.find(params[:id])
          ApplicationRecord.transaction do
            inst.update!(params.require(:institution).permit(:name, :district, :active))
            Audit.record!(action: "institution.updated", record: inst, changes: inst.saved_changes.except("updated_at"))
          end
          render json: View.institution(inst)
        end

        def link
          bank = Institution.blood_banks.find(params[:id])
          link = ApplicationRecord.transaction do
            l = ServiceLink.find_or_initialize_by(blood_bank: bank, hospital_id: params.require(:hospital_id))
            l.update!(active: ActiveModel::Type::Boolean.new.cast(params.fetch(:active, true)))
            Audit.record!(action: "service_link.updated", record: l, changes: { active: l.active })
            l
          end
          render json: link.slice(:id, :blood_bank_id, :hospital_id, :active)
        end
      end
    end
  end
end
