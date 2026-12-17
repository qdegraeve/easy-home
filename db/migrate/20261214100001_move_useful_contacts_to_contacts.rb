# The "Contact utile" infos become addresses (ADR 0029): title -> name, decrypted value -> phone, detail -> notes,
# category "other". A value that does not fit a phone number goes at the top of the notes instead. The infos of that
# kind are then deleted. An info whose text would not fit an address (notes over 1 000 characters) is never cut: it
# stays an info, of kind "other" ("Autre"), whole and editable. Not reversible: the contacts created here are not
# marked, so they cannot be told apart.
class MoveUsefulContactsToContacts < ActiveRecord::Migration[8.1]
  PHONE_MAX = 30
  NOTES_MAX = 1_000

  class MigrationHouseholdInfo < ActiveRecord::Base
    self.table_name = "household_infos"

    encrypts :value
  end

  class MigrationContact < ActiveRecord::Base
    self.table_name = "contacts"
  end

  def up
    MigrationHouseholdInfo.where(kind: "contact").find_each do |info|
      phone, notes = phone_and_notes(info)
      if notes.to_s.length > NOTES_MAX
        info.update!(kind: "other")
        say("Info #{info.id} kept as \"other\": too long for an address")
        next
      end

      MigrationContact.create!(
        household_id: info.household_id,
        name: info.title.to_s.strip,
        category: "other",
        phone:,
        notes:,
        favorite: false,
        created_at: info.created_at,
        updated_at: info.updated_at
      )
      info.destroy!
    end
  end

  def down
    raise(ActiveRecord::IrreversibleMigration)
  end

  private

  def phone_and_notes(info)
    value = info.value.to_s.strip
    detail = info.detail.to_s.strip
    return [ value.presence, detail.presence ] if value.length <= PHONE_MAX

    [ nil, [ value, detail ].compact_blank.join("\n") ]
  end
end
