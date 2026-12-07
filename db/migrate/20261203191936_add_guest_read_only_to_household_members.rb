class AddGuestReadOnlyToHouseholdMembers < ActiveRecord::Migration[8.1]
  def change
    add_column :household_members, :guest_read_only, :boolean, default: false, null: false
  end
end
