# A guest may be given the kitchen (docs/conception/plusieurs-foyers.md, § 6): the recipes of the household, their
# opinion, "faite" and notes, during their period, apart from "Tout ouvrir". Off for every existing guest.
class AddGuestKitchenAccessToHouseholdMembers < ActiveRecord::Migration[8.1]
  def change
    add_column :household_members, :guest_kitchen_access, :boolean, null: false, default: false
  end
end
