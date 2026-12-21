module Inventory
  module Stock
    module_function

    def counts(bank_id)
      found = BloodUnit.available
                       .for_bank(bank_id)
                       .group(:blood_group, :component_type)
                       .count

      BloodTypes::GROUPS.to_h do |group|
        components = BloodTypes::COMPONENTS.to_h do |component|
          [ component, found[[ group, component ]] || 0 ]
        end
        [ group, components ]
      end
    end
  end
end
