# The AI (plant analyses, questions) runs on the owner's personal Claude plan (ADR 0008): only the accounts he allows
# use it, set from the console (bin/rails accounts:ai). The first account, created from the console with the app, is
# the owner's: it keeps the AI.
class AddAiEnabledToUsers < ActiveRecord::Migration[8.1]
  def up
    add_column :users, :ai_enabled, :boolean, null: false, default: false
    execute("UPDATE users SET ai_enabled = true WHERE id = (SELECT MIN(id) FROM users)")
  end

  def down
    remove_column :users, :ai_enabled
  end
end
