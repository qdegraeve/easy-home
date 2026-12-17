# Useful addresses of a household (ADR 0029, "Adresses"): a doctor, a plumber, a restaurant, a shop. In clear, unlike
# the practical information: a phone number is not a secret.
class CreateContacts < ActiveRecord::Migration[8.1]
  def change
    create_table :contacts do |t|
      t.references :household, null: false, foreign_key: true
      t.string :name, null: false, limit: 100
      t.string :category, null: false
      t.string :phone, limit: 30
      t.string :address, limit: 300
      t.string :url, limit: 500
      t.text :notes
      t.boolean :favorite, null: false, default: false
      t.timestamps
    end
  end
end
