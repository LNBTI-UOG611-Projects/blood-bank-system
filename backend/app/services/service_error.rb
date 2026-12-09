# Raised by services when a business rule says "no" (e.g. "You cannot disable your own account").
# ApplicationController turns it into a 422 with the message under the right field.
class ServiceError < StandardError
  attr_reader :field

  def initialize(message, field: :base)
    super(message)
    @field = field
  end
end
