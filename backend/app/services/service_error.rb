# Raised by services when a business rule says "no" (e.g. "You cannot disable your own account").
# ApplicationController turns it into JSON with the message under the right field.
#
#   raise ServiceError.new("Choose a blood group", field: :blood_group)             # 422 (default)
#   raise ServiceError.new("Unit was reserved first", field: :unit_ids, status: :conflict)   # 409
class ServiceError < StandardError
  attr_reader :field, :status

  def initialize(message, field: :base, status: :unprocessable_content)
    super(message)
    @field = field
    @status = status
  end
end
