# Shared vocabularies (PRD §3, §5). Keep in sync with frontend/src/utils/vocabulary.js.
module Bbms
  module Vocabulary
    BLOOD_GROUPS = %w[A+ A- B+ B- AB+ AB- O+ O-].freeze
    # Synthetic component categories; shelf life comes from the active rule set.
    COMPONENTS = %w[WholeBlood RedCells Platelets Plasma].freeze
    URGENCIES = %w[High Standard].freeze

    ROLES = %w[donor sponsor hospital_requester medical_officer technician camp_manager bank_manager admin].freeze
    STAFF_ROLES = %w[hospital_requester medical_officer technician camp_manager bank_manager admin].freeze
    BANK_ROLES = %w[medical_officer technician camp_manager bank_manager].freeze
    HOSPITAL_ROLES = %w[hospital_requester].freeze
  end
end
