module Api
  module V1
    module Technician
      class DonorsController < BaseController
        def index
          donors = ::Donor.where(status: "active").includes(:donor_deferrals).order(:full_name)
          if params[:query].present?
            query = "%#{ActiveRecord::Base.sanitize_sql_like(params[:query].to_s.strip)}%"
            donors = donors.where("full_name ILIKE ? OR CAST(id AS TEXT) ILIKE ?", query, query)
          end
          rows = donors.limit(50).to_a
          bookings = open_bookings(rows)
          render json: { donors: rows.map { |donor| donor.as_technician_json.merge(camp_bookings: bookings.fetch(donor.id, [])) } }
        end

        private

        # Open bookings for camps of this blood bank, so a donation can be linked to the camp:
        #   { donor_id => [{ id: 5, camp_name: "Town Hall camp", starts_at: ... }] }
        def open_bookings(donors)
          camps = BloodCamp.for_bank(bank.id).where(status: "published")
          Appointment.where(donor_id: donors.map(&:id), status: "booked", camp_id: camps.select(:id))
                     .includes(:camp).order(:scheduled_at, :id).group_by(&:donor_id)
                     .transform_values { |list| list.map { |a| { id: a.id, camp_name: a.camp.name, starts_at: a.camp.starts_at } } }
        end
      end
    end
  end
end
