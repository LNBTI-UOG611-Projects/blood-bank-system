# FR-42/FR-43. Append-only (enforced by a database trigger as well).
class AuditEvent < ApplicationRecord
  belongs_to :actor, class_name: "User", optional: true
  belongs_to :institution, optional: true

  validates :action, presence: true

  def readonly? = persisted?
end
