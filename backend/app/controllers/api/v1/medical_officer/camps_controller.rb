module Api
  module V1
    module MedicalOfficer
      # FR-09: camp publication approval for the officer's own blood bank.
      class CampsController < BaseController
        VIEWS = {
          "pending" => { status: "pending_approval" },
          "published" => { status: "published" },
          "returned" => { status: "draft" }, # rejected camps go back to draft with a reason
          "all" => {}
        }.freeze

        # GET /api/v1/medical_officer/camps?view=pending|published|returned|all&page=1
        #   pending (default): soonest camp first, because it is the most urgent to review
        def index
          view = VIEWS.key?(params[:view]) ? params[:view] : "pending"
          camps = BloodCamp.for_bank(bank.id).where(VIEWS[view]).includes(:manager, :approver, :blood_bank)
          camps = camps.where.not(rejection_reason: nil) if view == "returned"
          camps = view == "pending" ? camps.order(:starts_at, :id) : camps.order(starts_at: :desc, id: :desc)

          rows, meta = paged(camps)
          rows = rows.to_a
          sponsors = camp_sponsors(rows.map(&:id))
          render json: { camps: rows.map { |c| camp_json(c, sponsors) }, counts: tab_counts, meta: meta }
        end

        # POST /api/v1/medical_officer/camps/:id/approve  { "note": "optional comment to the camp manager" }
        def approve
          camp = Camps::Approve.call!(actor: current_user, camp: find_camp, note: params[:note], ip: request.remote_ip)
          render json: { camp: camp_json(camp, camp_sponsors([camp.id])), counts: tab_counts }
        end

        # POST /api/v1/medical_officer/camps/:id/reject  { "reason": "..." }
        def reject
          camp = Camps::Reject.call!(actor: current_user, camp: find_camp, reason: params[:reason], ip: request.remote_ip)
          render json: { camp: camp_json(camp, camp_sponsors([camp.id])), counts: tab_counts }
        end

        private

        # Numbers on the tabs: { "pending" => 3, "published" => 12, "returned" => 1, "all" => 18 }
        def tab_counts
          camps = BloodCamp.for_bank(bank.id)
          VIEWS.to_h do |view, where|
            scope = camps.where(where)
            scope = scope.where.not(rejection_reason: nil) if view == "returned"
            [view, scope.count]
          end
        end

        # Another bank's camp is "not found" (404), so ids of other banks are not revealed
        def find_camp
          BloodCamp.for_bank(bank.id).find(params[:id])
        end
      end
    end
  end
end
