# A guest access without subject_id opens a whole type (all the plants of the household, ADR 0024). One per type and
# guest: the unique index treats nulls as equal.
class AllowWholeTypeGuestAccesses < ActiveRecord::Migration[8.1]
  def change
    change_column_null :guest_accesses, :subject_id, true
    remove_index(
      :guest_accesses,
      %i[household_member_id subject_type subject_id],
      name: "index_guest_accesses_unique",
      unique: true
    )
    add_index(
      :guest_accesses,
      %i[household_member_id subject_type subject_id],
      name: "index_guest_accesses_unique",
      unique: true,
      nulls_not_distinct: true
    )
  end
end
