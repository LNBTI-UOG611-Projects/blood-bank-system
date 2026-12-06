require "test_helper"

# AC-06, AC-07.
class CampsAndSponsorshipTest < ActiveSupport::TestCase
  def camp
    @camp ||= Camp.create!(blood_bank: world[:bank_a], name: "Synthetic Camp", location: "Hall",
                           starts_at: 3.days.from_now, ends_at: 3.days.from_now + 6.hours, created_by: world[:camp_mgr])
  end

  test "camp cannot publish without Medical Officer approval" do
    assert_raises(Bbms::IllegalTransition) { camp.transition_to!("Published", actor: world[:camp_mgr]) }
    Camps::Workflow.submit!(camp: camp, actor: world[:camp_mgr])
    assert_raises(Bbms::Forbidden) { Camps::Workflow.approve!(camp: camp, actor: world[:camp_mgr]) }
    Camps::Workflow.approve!(camp: camp, actor: world[:mo])
    assert_equal "Published", camp.status
  end

  test "rejection returns to Draft with reason" do
    Camps::Workflow.submit!(camp: camp, actor: world[:camp_mgr])
    Camps::Workflow.reject!(camp: camp, actor: world[:mo], reason: "Clashes with another camp")
    assert_equal "Draft", camp.status
    assert_equal "Clashes with another camp", camp.rejection_reason
  end

  test "material change to a published camp requires renewed approval" do
    Camps::Workflow.submit!(camp: camp, actor: world[:camp_mgr])
    Camps::Workflow.approve!(camp: camp, actor: world[:mo])
    Camps::Workflow.update!(camp: camp, actor: world[:camp_mgr], attrs: { organizer_contact: "Desk 2" })
    assert_equal "Published", camp.status
    Camps::Workflow.update!(camp: camp, actor: world[:camp_mgr], attrs: { location: "New Hall" })
    assert_equal "PendingApproval", camp.status
  end

  test "sponsorship lifecycle and no payment amounts" do
    offer = SponsorshipOffer.create!(sponsor: world[:sponsor], camp: camp, description: "Tea and biscuits")
    offer.transition_to!("Accepted", actor: world[:camp_mgr])
    offer.transition_to!("Fulfilled", actor: world[:camp_mgr])
    assert offer.terminal?
    assert_raises(Bbms::IllegalTransition) { offer.transition_to!("Withdrawn", actor: world[:sponsor_user]) }

    paid = SponsorshipOffer.new(sponsor: world[:sponsor], camp: camp, description: "Rs. 50,000 cash payment")
    refute paid.valid?
  end
end
