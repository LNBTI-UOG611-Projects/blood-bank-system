require "test_helper"

# The shared error every role's services raise: 422 unless the service asks for another status.
class ServiceErrorTest < ActiveSupport::TestCase
  test "defaults to 422 on the base field, so older calls behave as before" do
    error = ServiceError.new("No")
    assert_equal [ "No", :base, :unprocessable_content ], [ error.message, error.field, error.status ]
  end

  test "a service can ask for 409 conflict" do
    error = ServiceError.new("Unit was reserved first", field: :unit_ids, status: :conflict)
    assert_equal [ :unit_ids, :conflict ], [ error.field, error.status ]
  end

  test "a reservation is expired once its hold time is over" do
    assert Reservation.new(expires_at: 1.minute.ago).expired?
    refute Reservation.new(expires_at: 1.minute.from_now).expired?
  end
end
