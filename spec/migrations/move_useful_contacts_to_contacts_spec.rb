require "rails_helper"
require Rails.root.join("db/migrate/20261214100001_move_useful_contacts_to_contacts")

# Data transformation (docs/tests.md): the "Contact utile" infos become addresses, the other infos stay.
RSpec.describe MoveUsefulContactsToContacts do
  let(:migration) { described_class.new.tap { _1.verbose = false } }
  let(:household) { create(:household) }

  # An info as it was before, its value encrypted by the same keys as the app.
  def old_info(kind, title, value, household: self.household, **attributes)
    described_class::MigrationHouseholdInfo.create!(
      household_id: household.id,
      kind:,
      title:,
      value:,
      created_at: 3.days.ago,
      updated_at: 2.days.ago,
      **attributes
    )
  end

  it "turns each contact info into a valid address of its household, keeping its dates, then deletes it" do
    doctor = old_info("contact", "Dr Martin", "0262 00 00 00", detail: "Pédiatre, rendez-vous le matin")
    other_household = create(:household)
    plumber = old_info("contact", "Plombier", "0692 00 00 00", household: other_household)

    migration.up

    contact = household.contacts.sole
    expect(contact).to have_attributes(
      name: "Dr Martin",
      category: "other",
      phone: "0262 00 00 00",
      notes: "Pédiatre, rendez-vous le matin",
      favorite: false,
      created_at: doctor.created_at,
      updated_at: doctor.updated_at
    )
    expect(Contact.find(contact.id)).to be_valid
    expect(other_household.contacts.sole).to have_attributes(name: "Plombier", phone: "0692 00 00 00", notes: nil)
    expect(HouseholdInfo.where(id: [ doctor.id, plumber.id ])).to be_empty
  end

  it "puts a value too long for a phone number at the top of the notes" do
    old_info("contact", "Mairie", "Numéro d'astreinte : #{'0262 00 00 00, ' * 4}", detail: "Hors horaires")

    migration.up

    contact = household.contacts.sole
    expect(contact.phone).to be_nil
    expect(contact.notes).to start_with("Numéro d'astreinte : 0262 00 00 00").and end_with("\nHors horaires")
    expect(Contact.find(contact.id)).to be_valid
  end

  it "keeps an info too long for an address as an info of kind other, never cut" do
    info = old_info("contact", "N" * 100, "x" * 500, detail: "d" * 900)

    migration.up

    expect(household.contacts).to be_empty
    expect(HouseholdInfo.find(info.id)).to have_attributes(kind: "other", value: "x" * 500, detail: "d" * 900)
    expect(HouseholdInfo.find(info.id)).to be_valid
  end

  it "keeps a name of the longest title allowed, the address valid" do
    old_info("contact", "N" * 100, "0262 00 00 00")

    migration.up

    expect(Contact.find(household.contacts.sole.id)).to have_attributes(name: "N" * 100).and(be_valid)
  end

  it "leaves the other infos untouched, with their encrypted value" do
    wifi = old_info("wifi", "Wi-Fi", "mot-de-passe", detail: "Maison", sensitive: true)

    migration.up

    expect(HouseholdInfo.find(wifi.id)).to have_attributes(kind: "wifi", value: "mot-de-passe", detail: "Maison")
    expect(household.contacts).to be_empty
  end

  it "is not reversible: the created addresses are not marked" do
    expect { migration.down }.to raise_error(ActiveRecord::IrreversibleMigration)
  end
end
