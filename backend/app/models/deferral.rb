# FR-23 (Should): coded deferral; the system infers no clinical reason or policy.
class Deferral < ApplicationRecord
  belongs_to :donor
  belongs_to :recorded_by, class_name: "User"

  validates :code, :starts_on, presence: true
end
