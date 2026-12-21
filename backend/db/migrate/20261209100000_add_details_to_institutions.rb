# Step 9.3 (schema v1, table 1): contact details, bank type and an active flag for institutions.
class AddDetailsToInstitutions < ActiveRecord::Migration[8.1]
  def change
    add_column :institutions, :district,  :string
    add_column :institutions, :phone,     :string
    add_column :institutions, :bank_type, :string                             # blood banks only
    add_column :institutions, :active,    :boolean, null: false, default: true

    add_check_constraint :institutions,
                         "bank_type IS NULL OR (kind = 'blood_bank' AND bank_type IN ('national_centre', 'cluster_centre', 'hospital_bank'))",
                         name: "institutions_bank_type_valid"
  end
end
