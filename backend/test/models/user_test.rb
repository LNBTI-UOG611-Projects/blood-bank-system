require "test_helper"

# FR-01 / FR-02 / FR-03: account rules
class UserTest < ActiveSupport::TestCase
  def new_user(**attrs)
    User.new({ email: "new@bbms.test", full_name: "Test New", password: "Synthetic#2026", role: "donor" }.merge(attrs))
  end

  test "a donor with no institution is valid" do
    assert new_user.valid?
  end

  test "email is stored in lower case without spaces" do
    user = new_user(email: "  New.Person@BBMS.test ")
    assert_equal "new.person@bbms.test", user.email
  end

  test "email must be unique" do
    user = new_user(email: "ADMIN@bbms.test")
    assert_not user.valid?
    assert_includes user.errors[:email], "has already been taken"
  end

  test "password must have at least 8 characters" do
    assert_not new_user(password: "short").valid?
  end

  test "unknown role is rejected" do
    user = new_user(role: "superuser")
    assert_not user.valid?
    assert user.errors[:role].any?
  end

  test "a technician must belong to a blood bank" do
    assert_not new_user(role: "technician").valid?
    assert_not new_user(role: "technician", institution: institutions(:colombo_hospital)).valid?
    assert new_user(role: "technician", institution: institutions(:colombo_bank)).valid?
  end

  test "a hospital requester must belong to a hospital" do
    assert_not new_user(role: "hospital_requester", institution: institutions(:colombo_bank)).valid?
    assert new_user(role: "hospital_requester", institution: institutions(:colombo_hospital)).valid?
  end

  test "donors, sponsors and admins have no institution" do
    user = new_user(role: "admin", institution: institutions(:colombo_bank))
    assert_not user.valid?
    assert user.errors[:institution].any?
  end

  test "nobody can be placed in an inactive institution" do
    user = new_user(role: "technician", institution: institutions(:closed_bank))
    assert_not user.valid?
    assert_includes user.errors[:institution], "is inactive"
  end

  test "disable! switches the account off and cancels every login token" do
    tech = users(:technician)
    assert_difference -> { tech.reload.session_version }, 1 do
      tech.disable!
    end
    assert_not tech.active?
    assert_not_nil tech.disabled_at
  end

  test "the API view never contains the password hash" do
    data = users(:technician).as_api_json
    assert_not data.key?(:password_digest)
    assert_not data.key?(:session_version)
    assert_equal "Colombo Blood Bank (test)", data[:institution][:name]
  end

  test "bio is limited to 500 characters" do
    assert_not new_user(bio: "x" * 501).valid?
    assert new_user(bio: "x" * 500).valid?
  end

  test "the picture must be a small JPEG, PNG or WebP image" do
    assert new_user(avatar: "data:image/jpeg;base64,/9j/4AAQSkZJRg==").valid?
    assert_not new_user(avatar: "https://example.com/me.png").valid?
    assert_not new_user(avatar: "data:image/svg+xml;base64,PHN2Zz4=").valid?
    assert_not new_user(avatar: "data:image/png;base64," + "A" * 200_000).valid?
  end
end
