# A disabled account (ADR 0025) can no longer sign in; its address stays taken.
class AddDisabledAtToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :disabled_at, :datetime
  end
end
