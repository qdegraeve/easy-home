# A guest may be given the shopping list (docs/conception/liste-de-courses.md, § 4): apart from "Tout ouvrir", which
# opens the tasks; during their period, like the rest of their access. Off for every existing guest.
class AddGuestShoppingAccessToHouseholdMembers < ActiveRecord::Migration[8.1]
  def change
    add_column :household_members, :guest_shopping_access, :boolean, null: false, default: false
  end
end
