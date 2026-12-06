# FR-07: Medical Officer maintains donor records; technicians look donors up to
# record donations and deferrals. Bank-scoped by the donor's home bank.
module Api
  module V1
    class DonorsController < ApplicationController
      before_action -> { allow!(:medical_officer, :technician) }

      def index
        donors = Donor.where(home_bank_id: current_user.blood_bank_id).order(:display_name)
        if (q = params[:q].presence)
          donors = donors.where("display_name ILIKE :q OR phone ILIKE :q", q: "%#{Donor.sanitize_sql_like(q)}%")
        end
        donors = donors.where(blood_group: params[:blood_group]) if params[:blood_group].present?
        render json: donors.limit(200).map { |d| View.donor(d) }
      end

      def show
        donor = scoped_donor
        render json: View.donor(donor).merge(
          donations: donor.donations.order(collected_at: :desc).limit(20).map { |d| View.own_donation(d) },
          deferrals: donor.deferrals.order(starts_on: :desc).map { |x| x.slice(:id, :code, :starts_on, :ends_on) }
        )
      end

      def create
        allow!(:medical_officer)
        donor = ApplicationRecord.transaction do
          d = Donor.create!(donor_params.merge(home_bank_id: current_user.blood_bank_id,
                                               consent_source: "recorded by medical officer", consent_recorded_at: Time.current))
          Audit.record!(action: "donor.created", record: d)
          d
        end
        render json: View.donor(donor), status: :created
      end

      def update
        allow!(:medical_officer)
        donor = scoped_donor
        ApplicationRecord.transaction do
          donor.update!(donor_params)
          Audit.record!(action: "donor.updated", record: donor, changes: donor.saved_changes.except("updated_at"))
        end
        render json: View.donor(donor)
      end

      # FR-23 (Should): coded deferral recorded by a technician.
      def defer
        allow!(:technician)
        donor = scoped_donor
        deferral = ApplicationRecord.transaction do
          x = donor.deferrals.create!(params.require(:deferral).permit(:code, :starts_on, :ends_on).merge(recorded_by: current_user))
          Audit.record!(action: "donor.deferral_recorded", record: x, changes: { code: x.code })
          x
        end
        render json: deferral.slice(:id, :code, :starts_on, :ends_on), status: :created
      end

      private

      def scoped_donor
        donor = Donor.find(params[:id])
        scoped!(donor, donor.home_bank_id)
      end

      def donor_params
        params.require(:donor).permit(:display_name, :blood_group, :phone, :email, :district,
                                      :communication_preference, :do_not_contact, :callup_suppressed)
      end
    end
  end
end
