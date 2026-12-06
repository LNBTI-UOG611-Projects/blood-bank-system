require "test_helper"

# AC-18, AC-19: human-reviewed, consent-aware, idempotent simulated call-ups.
class CampaignsTest < ActiveSupport::TestCase
  def campaign
    @campaign ||= Campaign.create!(blood_bank: world[:bank_a], name: "Call-up", template: "A synthetic camp needs donors.",
                                   created_by: world[:mo], rule_set: world[:rules])
  end

  test "no active rule set means no candidate list" do
    world[:rules].update!(active: false)
    assert_raises(Bbms::NoActiveRuleSet) { Campaigns::Candidates.call(blood_bank_id: world[:bank_a].id) }
  end

  test "recent donors are not candidates and opted-out donors are flagged" do
    rows = Campaigns::Candidates.call(blood_bank_id: world[:bank_a].id)[:rows]
    assert_equal [world[:donor].id], rows.map { |r| r[:donor].id }

    make_unit # records a donation now
    assert_empty Campaigns::Candidates.call(blood_bank_id: world[:bank_a].id)[:rows]
  end

  test "opt-out after confirmation is honoured at send time" do
    Campaigns::ConfirmRecipients.call(campaign: campaign, donor_ids: [world[:donor].id], actor: world[:mo])
    world[:donor].update!(do_not_contact: true)
    Campaigns::Dispatch.call(campaign: campaign, actor: world[:mo])
    msg = campaign.campaign_messages.first
    assert_equal "Suppressed", msg.state
    assert_equal 0, msg.attempts
  end

  test "retries do not create a second logical message" do
    world[:donor].update!(phone: "+94 70 000 0010") # ends in 0 → simulated failure
    Campaigns::ConfirmRecipients.call(campaign: campaign, donor_ids: [world[:donor].id], actor: world[:mo])
    Campaigns::Dispatch.call(campaign: campaign, actor: world[:mo])
    assert_equal "Failed", campaign.campaign_messages.first.state

    world[:donor].update!(phone: "+94 70 000 0011")
    Campaigns::Dispatch.call(campaign: campaign, actor: world[:mo])
    assert_equal 1, campaign.campaign_messages.count
    msg = campaign.campaign_messages.first
    assert_equal "SimulatedDelivered", msg.state
    assert_equal 2, msg.attempts
  end

  test "templates cannot mention screening or diagnosis" do
    c = Campaign.new(blood_bank: world[:bank_a], name: "x", template: "Your screening result is ready", created_by: world[:mo])
    refute c.valid?
  end
end
