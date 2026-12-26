module Api
  module V1
    module MedicalOfficer
      # Every Medical Officer In-Charge endpoint: role check + the officer's OWN blood bank only.
      # The officer approves camps, manages donor records and call-ups, but never registers,
      # screens or issues units (PRD §3, least privilege).
      class BaseController < ApplicationController
        include BankScoped

        before_action -> { require_role!(:medical_officer) }
        before_action :require_active_bank!

        private

        # "0771234521" → "077 ••• 4521" (Figma call-up screen). Enough to recognise, not to copy.
        def mask_phone(phone)
          digits = phone.to_s.gsub(/\D/, "")
          return "•••" if digits.length < 7

          "#{digits[0, 3]} ••• #{digits[-4..]}"
        end

        def camp_json(camp, sponsors = {})
          camp.as_api_json.merge(
            manager_name: camp.manager&.full_name,
            approved_by_name: camp.approver&.full_name,
            approved_at: camp.approved_at,
            updated_at: camp.updated_at,
            sponsors: sponsors[camp.id] || []
          )
        end

        # { camp_id => ["Lanka Foods (Pvt) Ltd", ...] }: sponsor offers that are still on (not declined / withdrawn).
        # Plain SQL on purpose: the Sponsor and CampSponsorship models belong to the sponsor feature (Migara),
        # so this file never conflicts with his. Names only, never phone numbers.
        def camp_sponsors(camp_ids)
          return {} if camp_ids.empty?

          sql = BloodCamp.sanitize_sql_array([<<~SQL, camp_ids])
            SELECT cs.camp_id, COALESCE(s.organisation_name, s.contact_person)
            FROM camp_sponsorships cs JOIN sponsors s ON s.id = cs.sponsor_id
            WHERE cs.camp_id IN (?) AND cs.status IN ('proposed', 'accepted', 'fulfilled')
            ORDER BY cs.id
          SQL
          BloodCamp.connection.select_rows(sql).each_with_object({}) do |(camp_id, name), out|
            list = (out[camp_id.to_i] ||= [])
            list << name unless list.include?(name)
          end
        end
      end
    end
  end
end
