module Api
  module V1
    module MedicalOfficer
      # FR-37 / FR-38 / FR-39: SMS call-up campaigns of the officer's own blood bank.
      # Every message goes through Sms::SimulatedGateway: nothing is really sent (PRD glossary).
      class CampaignsController < BaseController
        # GET /api/v1/medical_officer/campaigns?page=1   newest first, with message counts
        def index
          rows, meta = paged(call_ups.includes(:creator, :approver, :rule_set).order(id: :desc))
          rows = rows.to_a
          counts = message_counts(rows.map(&:id))
          render json: { campaigns: rows.map { |c| campaign_json(c, counts[c.id]) }, meta: meta }
        end

        # GET /api/v1/medical_officer/campaigns/:id?status=failed&page=1   one campaign and its recipients
        def show
          campaign = find_campaign
          logs = campaign.sms_logs.includes(:donor).order(:id)
          logs = logs.where(status: params[:status]) if SmsLog::STATUSES.include?(params[:status])
          rows, meta = paged(logs)
          render json: { campaign: campaign_json(campaign, message_counts([campaign.id])[campaign.id]),
                         recipients: rows.map { |l| recipient_json(l) }, meta: meta }
        end

        # POST /api/v1/medical_officer/campaigns
        #   { "blood_group": "O-", "district": "Colombo", "last_before": "2026-07-10",
        #     "donor_ids": [21, 24], "message": "Urgent: O- blood is needed …" }
        # Makes a DRAFT only. Sending is a separate step (deliver) so the officer approves it.
        def create
          result = Campaigns::Create.call!(actor: current_user, blood_group: params[:blood_group], district: params[:district],
                                           last_before: date_param, donor_ids: params[:donor_ids], message: params[:message],
                                           ip: request.remote_ip)
          campaign = result.campaign
          render json: { campaign: campaign_json(campaign, message_counts([campaign.id])[campaign.id]), skipped: result.skipped },
                 status: :created
        end

        # POST /api/v1/medical_officer/campaigns/:id/deliver   approve + send the queued messages (simulated)
        def deliver
          sent(Campaigns::Send.call!(actor: current_user, campaign: find_campaign, ip: request.remote_ip))
        end

        # POST /api/v1/medical_officer/campaigns/:id/retry_failed   failed messages only, consent rechecked
        def retry_failed
          sent(Campaigns::Send.call!(actor: current_user, campaign: find_campaign, retry_failed: true, ip: request.remote_ip))
        end

        # POST /api/v1/medical_officer/campaigns/:id/cancel   { "reason": "..." }   drafts only
        def cancel
          campaign = Campaigns::Cancel.call!(actor: current_user, campaign: find_campaign, reason: params[:reason], ip: request.remote_ip)
          render json: { campaign: campaign_json(campaign, message_counts([campaign.id])[campaign.id]) }
        end

        # POST /api/v1/medical_officer/campaigns/:id/reply   { "log_id": 5, "response": "accepted" | "declined" }
        def reply
          log = find_campaign.sms_logs.find(params[:log_id])
          log = Campaigns::RecordReply.call!(actor: current_user, log: log, response: params[:response], ip: request.remote_ip)
          render json: { recipient: recipient_json(log) }
        end

        private

        def call_ups
          SmsCampaign.call_ups.for_bank(bank.id)
        end

        # Another bank's campaign is "not found" (404)
        def find_campaign
          call_ups.find(params[:id])
        end

        def sent(result)
          campaign = find_campaign
          render json: { result: result, campaign: campaign_json(campaign, message_counts([campaign.id])[campaign.id]) }
        end

        def date_param
          Date.iso8601(params[:last_before]) if params[:last_before].present?
        rescue Date::Error
          raise ServiceError.new("Last donation before must be a date (YYYY-MM-DD)", field: :last_before)
        end

        EMPTY_COUNTS = (SmsLog::STATUSES + SmsLog::RESPONSES).index_with(0).freeze

        # { campaign_id => { "queued" => 0, "delivered" => 3, ..., "accepted" => 1, "declined" => 0 } } in 2 queries
        def message_counts(ids)
          result = Hash.new { |h, k| h[k] = EMPTY_COUNTS.dup }
          SmsLog.where(sms_campaign_id: ids).group(:sms_campaign_id, :status).count.each { |(id, s), n| result[id][s] = n }
          SmsLog.where(sms_campaign_id: ids).where.not(response: nil).group(:sms_campaign_id, :response).count
                .each { |(id, r), n| result[id][r] = n }
          result
        end

        def campaign_json(c, counts)
          { id: c.id, label: c.label, blood_group: c.blood_group, district: c.district, status: c.status,
            message: c.message_template, target_count: c.target_count, counts: counts,
            rule_set_version: c.rule_set&.version, gateway: Sms::SimulatedGateway::NAME,
            created_by_name: c.creator&.full_name, created_at: c.created_at,
            approved_by_name: c.approver&.full_name, approved_at: c.approved_at }
        end

        # Masked phone only: the officer needs to recognise the donor, not copy the number
        def recipient_json(l)
          d = l.donor
          { id: l.id, donor_id: d.id, donor_code: format("DN-%05d", d.id), full_name: d.full_name,
            phone_masked: mask_phone(d.phone), status: l.status, attempts: l.attempts,
            last_attempt_at: l.last_attempt_at, response: l.response, responded_at: l.responded_at }
        end
      end
    end
  end
end
