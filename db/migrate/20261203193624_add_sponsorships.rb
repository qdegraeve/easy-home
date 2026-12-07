# Sponsorship (ADR 0024): an invitation without a place creates an account only; admins may send one.
class AddSponsorships < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :admin, :boolean, default: false, null: false
    change_column_null :invitations, :household_member_id, true
  end
end
