# Declares an allowed-transition table for a state column and records every
# change in state_transitions (PRD §5, FR-17, FR-27).
#
#   has_state_machine :state, transitions: BloodUnit::TRANSITIONS
#   unit.transition_to!("Available", actor: user, reason: "...")
module HasStateMachine
  extend ActiveSupport::Concern

  included do
    has_many :state_transitions, as: :record, dependent: :restrict_with_exception
  end

  class_methods do
    def has_state_machine(column, transitions:)
      class_attribute :state_column, default: column
      class_attribute :allowed_transitions, default: transitions.freeze

      validates column, inclusion: { in: transitions.keys }
    end
  end

  def can_transition_to?(to)
    Array(allowed_transitions[current_state]).include?(to)
  end

  def current_state
    public_send(state_column)
  end

  def terminal?
    Array(allowed_transitions[current_state]).empty?
  end

  # Raises Bbms::IllegalTransition when the move is not in the table.
  # Callers wrap this in a transaction together with the audit event.
  def transition_to!(to, actor:, reason: nil, attrs: {})
    from = current_state
    raise Bbms::IllegalTransition.new(self.class.name.titleize, from, to) unless can_transition_to?(to)

    assign_attributes(attrs.merge(state_column => to))
    save!
    state_transitions.create!(from_state: from, to_state: to, actor: actor, reason: reason, created_at: Time.current)
    self
  end
end
