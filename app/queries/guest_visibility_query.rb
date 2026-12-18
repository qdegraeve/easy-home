# What a user sees as a guest today (ADR 0019): in the households where they are a guest and their period includes
# today, the tasks of the subjects opened to them (a plant, an equipment, or the household for the tasks of the
# house), of the types opened whole (all the plants, ADR 0024), or all of them with "Tout ouvrir". Read by the
# policies, so that every screen, the digest and the reminders share one definition. Returns composable relations;
# managers and members are handled by the policies themselves.
#
#   GuestVisibilityQuery.new(user).tasks          # => Task relation
#   GuestVisibilityQuery.new(user).subjects(Plant) # => Plant relation
class GuestVisibilityQuery
  def initialize(user, on: Time.zone.today)
    @user = user
    @on = on
  end

  def tasks
    return Task.none unless user

    full = Task.where(household_id: guests.where(guest_full_access: true).select(:household_id))
    opened = Task.where(<<~SQL.squish, guests.select(:id))
      EXISTS (
        SELECT 1 FROM guest_accesses
        JOIN household_members ON household_members.id = guest_accesses.household_member_id
        WHERE guest_accesses.household_member_id IN (?)
          AND household_members.household_id = tasks.household_id
          AND (
            (guest_accesses.subject_type = tasks.subject_type
             AND (guest_accesses.subject_id = tasks.subject_id OR guest_accesses.subject_id IS NULL))
            OR (guest_accesses.subject_type = 'Household' AND tasks.subject_id IS NULL
                AND guest_accesses.subject_id = tasks.household_id)
          )
      )
    SQL
    full.or(opened)
  end

  # The plants or equipment opened to the guest (all of a household with "Tout ouvrir" or the whole type).
  def subjects(model)
    return model.none unless user

    opened = GuestAccess.where(household_member_id: guests.select(:id), subject_type: model.polymorphic_name)
    whole = guests.where(guest_full_access: true)
      .or(guests.where(id: opened.where(subject_id: nil).select(:household_member_id)))
    model.where(household_id: whole.select(:household_id))
      .or(model.where(id: opened.where.not(subject_id: nil).select(:subject_id)))
  end

  # The households whose shopping list is opened to the guest (all of it but the stores, which they only use).
  def shopping_household_ids
    return Household.none.select(:id) unless user

    guests.where(guest_shopping_access: true).select(:household_id)
  end

  # The households whose kitchen is opened to the guest: their recipes, opinions, "faite" and notes.
  def kitchen_household_ids
    return Household.none.select(:id) unless user

    guests.where(guest_kitchen_access: true).select(:household_id)
  end

  private

  attr_reader :user, :on

  def guests
    HouseholdMember.guests_on(on).where(user:)
  end
end
