# For staff who work INSIDE one blood bank (Blood Bank Manager, Medical Officer, Technician …).
# The bank always comes from the logged-in account, never from the URL or the form (FR-03).
#
#   class Api::V1::Technician::BaseController < ApplicationController
#     include BankScoped
#     before_action -> { require_role!(:technician) }
#     before_action :require_active_bank!
#   end
module BankScoped
  extend ActiveSupport::Concern

  PER_PAGE = 50

  private

  def bank
    @bank ||= current_user.institution
  end

  def require_active_bank!
    return if performed? # require_role! already answered 403
    return if bank&.blood_bank? && bank.active?

    render json: { error: "Your blood bank is switched off. Ask the Admin." }, status: :forbidden
  end

  def page
    [params[:page].to_i, 1].max
  end

  # [rows of this page, meta for the Pagination component]
  def paged(scope)
    total = scope.count
    [scope.offset((page - 1) * PER_PAGE).limit(PER_PAGE),
     { page: page, per_page: PER_PAGE, total: total, pages: (total / PER_PAGE.to_f).ceil }]
  end
end
