# FR-08/FR-09 camp lifecycle with Medical Officer approval.
module Camps
  class Workflow
    def self.submit!(camp:, actor:)
      move!(camp, "PendingApproval", actor, nil, "camp.submitted")
    end

    def self.approve!(camp:, actor:)
      raise Bbms::Forbidden.new("Only a Medical Officer In-Charge approves camp publication.") unless actor.medical_officer?
      move!(camp, "Published", actor, nil, "camp.approved", approved_by: actor, approved_at: Time.current)
    end

    def self.reject!(camp:, actor:, reason:)
      raise Bbms::Forbidden.new("Only a Medical Officer In-Charge reviews camps.") unless actor.medical_officer?
      raise Bbms::Error.new("A rejection reason is required.") if reason.blank?
      move!(camp, "Draft", actor, reason, "camp.rejected", rejection_reason: reason)
    end

    def self.complete!(camp:, actor:, outcome:)
      move!(camp, "Completed", actor, nil, "camp.completed", **outcome.to_h.symbolize_keys)
    end

    def self.cancel!(camp:, actor:, reason:)
      raise Bbms::Error.new("A cancellation reason is required.") if reason.blank?
      move!(camp, "Cancelled", actor, reason, "camp.cancelled", cancellation_reason: reason)
    end

    # Material edits to a Published camp require renewed approval (FR-09).
    def self.update!(camp:, actor:, attrs:)
      ApplicationRecord.transaction do
        camp.lock!
        raise Bbms::Error.new("#{camp.status} camps cannot be edited.") if camp.terminal?

        camp.assign_attributes(attrs)
        material = (camp.changed & Camp::MATERIAL_FIELDS).any?
        if camp.status == "Published" && material
          camp.transition_to!("PendingApproval", actor: actor, reason: "Material change requires renewed approval",
                              attrs: { approved_by: nil, approved_at: nil })
        else
          camp.save!
        end
        Audit.record!(action: "camp.updated", record: camp, actor: actor, changes: camp.saved_changes.except("updated_at"))
        camp
      end
    end

    def self.move!(camp, to, actor, reason, action, **attrs)
      ApplicationRecord.transaction do
        camp.lock!
        camp.transition_to!(to, actor: actor, reason: reason, attrs: attrs)
        Audit.record!(action: action, record: camp, actor: actor, reason: reason)
        camp
      end
    end
    private_class_method :move!
  end
end
