# JSON views. Each method returns only what the calling role may see; hospital
# views never include donor identity, unit IDs or screening detail (FR-04, AC-04).
module View
  module_function

  def user(u)
    { id: u.id, email: u.email, full_name: u.full_name, role: u.role, active: u.active,
      institution: u.institution && institution(u.institution), synthetic: u.synthetic }
  end

  def institution(i)
    { id: i.id, kind: i.kind, name: i.name, district: i.district, active: i.active, synthetic: i.synthetic }
  end

  def donor(d, detail: :full)
    base = { id: d.id, display_name: d.display_name, blood_group: d.blood_group, synthetic: d.synthetic }
    return base.merge(phone: d.phone) if detail == :camp # minimum contact for camp operations

    base.merge(phone: d.phone, email: d.email, district: d.district,
               communication_preference: d.communication_preference, consent_source: d.consent_source,
               consent_recorded_at: d.consent_recorded_at, do_not_contact: d.do_not_contact,
               callup_suppressed: d.callup_suppressed, suppression_reason: d.suppression_reason,
               home_bank_id: d.home_bank_id, last_donation_at: d.last_donation_at)
  end

  def sponsor(s)
    { id: s.id, kind: s.kind, display_name: s.display_name, contact_phone: s.contact_phone,
      contact_email: s.contact_email, active: s.active, synthetic: s.synthetic }
  end

  def camp(c)
    c.slice(:id, :name, :starts_at, :ends_at, :location, :organizer_contact, :capacity, :status,
            :rejection_reason, :cancellation_reason, :outcome_notes, :attended_count, :units_collected,
            :approved_at, :lock_version)
     .merge(blood_bank: { id: c.blood_bank_id, name: c.blood_bank.name },
            registered_count: c.camp_registrations.where.not(status: "Cancelled").count)
  end

  def public_camp(c)
    camp(c).slice(:id, :name, :starts_at, :ends_at, :location, :organizer_contact, :capacity, :status,
                  :blood_bank, :registered_count)
  end

  def offer(o, history: false)
    h = o.slice(:id, :description, :quantity_detail, :delivery_detail, :status, :decision_reason, :created_at, :lock_version)
         .merge(camp: { id: o.camp_id, name: o.camp.name }, sponsor: { id: o.sponsor_id, name: o.sponsor.display_name })
    history ? h.merge(history: transitions(o)) : h
  end

  def transitions(record)
    record.state_transitions.order(:created_at, :id).map do |t|
      { from: t.from_state, to: t.to_state, reason: t.reason, at: t.created_at, actor: t.actor&.full_name }
    end
  end

  def donation(d)
    d.slice(:id, :collected_at, :completion_state, :created_at)
     .merge(donor: { id: d.donor_id, display_name: d.donor.display_name, blood_group: d.donor.blood_group },
            camp: d.camp && { id: d.camp_id, name: d.camp.name },
            screening_status: d.latest_screening&.status,
            units: d.blood_units.map { |u| u.slice(:id, :unit_code, :component, :state) })
  end

  # Donor's own history: no internal screening detail (PRD §2.2).
  def own_donation(d)
    d.slice(:id, :collected_at).merge(camp: d.camp&.name, blood_bank: d.blood_bank.name)
  end

  def unit(u, at: Time.current)
    u.slice(:id, :unit_code, :blood_group, :component, :volume_ml, :collected_at, :expires_at,
            :location, :state, :state_reason, :lock_version)
     .merge(donation_id: u.donation_id, screening_status: u.screening_event&.status,
            rule_set: u.rule_set&.version, block_reasons: u.block_reasons(at),
            expired: u.expired?(at), synthetic: true)
  end

  def request(r, staff:)
    base = r.slice(:id, :blood_group, :component, :urgency, :state, :quantity_requested, :quantity_issued,
                   :submitted_at, :tier_entered_at, :reference_code, :note, :decision_reason, :lock_version)
            .merge(active_reserved: r.active_reserved_quantity, remaining: r.remaining_quantity,
                   hospital: { id: r.hospital_id, name: r.hospital.name },
                   blood_bank: { id: r.blood_bank_id, name: r.blood_bank.name })
    return base.merge(history: transitions(r).map { |t| t.except(:actor) }) unless staff

    base.merge(
      history: transitions(r),
      reservations: r.reservations.includes(:blood_unit, :issues).order(:created_at).map { |res| reservation(res) }
    )
  end

  def reservation(res)
    live_issue = res.issues.reject { |i| i.state == "Abandoned" }.last
    res.slice(:id, :state, :expires_at, :release_reason, :created_at)
       .merge(unit: res.blood_unit.slice(:id, :unit_code, :expires_at, :state),
              issue: live_issue && issue(live_issue))
  end

  def issue(i)
    i.slice(:id, :state, :confirmed_at, :created_at, :reservation_id)
     .merge(initiated_by: { id: i.initiated_by_id, name: i.initiated_by.full_name },
            confirmed_by: i.confirmed_by && { id: i.confirmed_by_id, name: i.confirmed_by.full_name },
            unit: i.blood_unit.slice(:id, :unit_code, :blood_group, :component, :expires_at),
            request_id: i.hospital_request_id)
  end

  def campaign(c, messages: false)
    h = c.slice(:id, :kind, :name, :blood_group_filter, :template, :status, :confirmed_at, :created_at)
         .merge(rule_set: c.rule_set&.version, camp: c.camp && { id: c.camp_id, name: c.camp.name },
                counts: c.campaign_messages.group(:state).count, simulated: true)
    return h unless messages

    h.merge(messages: c.campaign_messages.includes(:donor).order(:id).map do |m|
      m.slice(:id, :state, :attempts, :last_attempt_at, :suppression_reason, :response, :responded_at)
       .merge(donor: { id: m.donor_id, display_name: m.donor.display_name })
    end)
  end

  def audit(e)
    e.slice(:id, :action, :auditable_type, :auditable_id, :outcome, :reason, :changeset, :correlation_id, :created_at, :actor_role)
     .merge(actor: e.actor && { id: e.actor_id, name: e.actor.full_name }, institution_id: e.institution_id)
  end

  def rule_set(r)
    r.slice(:id, :version, :label, :source, :values, :active, :activated_at, :created_at)
  end
end
