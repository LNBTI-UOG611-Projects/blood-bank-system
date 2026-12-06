class StateTransition < ApplicationRecord
  belongs_to :record, polymorphic: true
  belongs_to :actor, class_name: "User", optional: true

  def readonly? = persisted?
end
