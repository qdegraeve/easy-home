# Practical information of a household (UX review v3, "Infos pratiques"): the Wi-Fi, the gate code, where the water
# meter is. The value is encrypted (Active Record Encryption: text, its ciphertext is longer than the value).
class CreateHouseholdInfos < ActiveRecord::Migration[8.1]
  def change
    create_table :household_infos do |t|
      t.references :household, null: false, foreign_key: true
      t.string :kind, null: false
      t.string :title, null: false
      t.text :value
      t.text :detail
      t.boolean :sensitive, null: false, default: false
      t.timestamps
    end
  end
end
