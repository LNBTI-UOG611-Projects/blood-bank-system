# Shared values from schema v1 — the SAME strings the database CHECK constraints allow.
# Use these instead of typing the values again (the frontend copy is src/utils/schema.js).
module BloodTypes
  GROUPS = %w[A+ A- B+ B- AB+ AB- O+ O-].freeze
  COMPONENTS = %w[whole_blood red_cells plasma platelets].freeze
end
