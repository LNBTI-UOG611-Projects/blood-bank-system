class ServiceError < StandardError
  attr_reader :field, :status

  def initialize(message, field: :base, status: :unprocessable_entity)
    super(message)
    @field = field
    @status = status
  end
end
