# FR-08/FR-09/FR-10.
module Api
  module V1
    class CampsController < ApplicationController
      STAFF = %i[camp_manager medical_officer bank_manager technician].freeze

      def index
        if current_user.donor? || current_user.sponsor?
          camps = Camp.published.where("ends_at >= ?", Time.current).order(:starts_at)
          return render(json: camps.includes(:blood_bank).map { |c| View.public_camp(c) })
        end
        allow!(*STAFF)
        camps = Camp.where(blood_bank_id: current_user.blood_bank_id).includes(:blood_bank).order(starts_at: :desc)
        camps = camps.where(status: params[:status]) if params[:status].present?
        render json: camps.map { |c| View.camp(c) }
      end

      def show
        camp = Camp.find(params[:id])
        if current_user.donor? || current_user.sponsor?
          raise ActiveRecord::RecordNotFound unless camp.status == "Published"
          return render(json: View.public_camp(camp))
        end
        allow!(*STAFF)
        scoped!(camp, camp.blood_bank_id)
        render json: View.camp(camp).merge(history: View.transitions(camp))
      end

      def create
        allow!(:camp_manager)
        camp = ApplicationRecord.transaction do
          c = Camp.create!(camp_params.merge(blood_bank_id: current_user.blood_bank_id, created_by: current_user, status: "Draft"))
          c.state_transitions.create!(to_state: "Draft", actor: current_user, created_at: Time.current)
          Audit.record!(action: "camp.created", record: c)
          c
        end
        render json: View.camp(camp), status: :created
      end

      def update
        allow!(:camp_manager)
        render json: View.camp(Camps::Workflow.update!(camp: staff_camp, actor: current_user, attrs: camp_params))
      end

      def submit
        allow!(:camp_manager)
        render json: View.camp(Camps::Workflow.submit!(camp: staff_camp, actor: current_user))
      end

      def approve
        allow!(:medical_officer)
        render json: View.camp(Camps::Workflow.approve!(camp: staff_camp, actor: current_user))
      end

      def reject
        allow!(:medical_officer)
        render json: View.camp(Camps::Workflow.reject!(camp: staff_camp, actor: current_user, reason: params[:reason]))
      end

      def complete
        allow!(:camp_manager)
        outcome = params.permit(:outcome_notes, :attended_count, :units_collected)
        render json: View.camp(Camps::Workflow.complete!(camp: staff_camp, actor: current_user, outcome: outcome))
      end

      def cancel
        allow!(:camp_manager)
        render json: View.camp(Camps::Workflow.cancel!(camp: staff_camp, actor: current_user, reason: params[:reason]))
      end

      # Camp Manager sees minimum donor contact data (PRD §7.2).
      def registrations
        allow!(:camp_manager)
        regs = staff_camp.camp_registrations.includes(:donor).order(:created_at)
        render json: regs.map { |r| r.slice(:id, :status, :attended_at, :created_at).merge(donor: View.donor(r.donor, detail: :camp)) }
      end

      # FR-10 (Should): donor preregistration. Duplicate and capacity rejected (AC-24).
      def register
        allow!(:donor)
        camp = Camp.published.find(params[:id])
        reg = camp.with_lock do
          raise Bbms::Conflict.new("This camp is full.") if camp.full?
          existing = camp.camp_registrations.find_by(donor: current_user.donor)
          raise Bbms::Conflict.new("You are already registered for this camp.") if existing && existing.status != "Cancelled"

          r = existing || camp.camp_registrations.build(donor: current_user.donor)
          r.update!(status: "Registered")
          Audit.record!(action: "camp.preregistered", record: r)
          r
        end
        render json: reg.slice(:id, :status, :camp_id), status: :created
      end

      def unregister
        allow!(:donor)
        reg = CampRegistration.find_by!(camp_id: params[:id], donor: current_user.donor)
        reg.update!(status: "Cancelled")
        Audit.record!(action: "camp.preregistration_cancelled", record: reg)
        head :no_content
      end

      def mark_attendance
        allow!(:camp_manager)
        reg = staff_camp.camp_registrations.find(params[:registration_id])
        status = params.require(:status)
        raise Bbms::Error.new("Status must be Attended or NoShow.") unless %w[Attended NoShow].include?(status)

        reg.update!(status: status, attended_at: status == "Attended" ? Time.current : nil)
        Audit.record!(action: "camp.attendance_recorded", record: reg, changes: { status: status })
        render json: reg.slice(:id, :status, :attended_at)
      end

      private

      def staff_camp
        camp = Camp.find(params[:id])
        scoped!(camp, camp.blood_bank_id)
      end

      def camp_params
        params.require(:camp).permit(:name, :starts_at, :ends_at, :location, :organizer_contact, :capacity)
      end
    end
  end
end
