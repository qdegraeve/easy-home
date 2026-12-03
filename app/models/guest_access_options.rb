# The subjects that can be opened to a guest, for the form (members/_guest_access): the tasks of the house, then all
# the plants ("Plant:all", ADR 0024) and each active plant, then all the equipment and each one, with its key
# ("Plant:3").
class GuestAccessOptions
  Option = Data.define(:key, :label, :group)

  def initialize(household)
    @household = household
  end

  def each(&)
    options.each(&)
  end

  def options
    @options ||= [ Option.new("Household:#{@household.id}", I18n.t("members.guest_access.house_tasks"), :house) ] +
      [ whole(:plants, "Plant") ] +
      @household.plants.active.order(:name).map { Option.new("Plant:#{_1.id}", _1.name, :plants) } +
      [ whole(:equipment, "Equipment") ] +
      @household.equipment.order(:name).map { Option.new("Equipment:#{_1.id}", _1.name, :equipment) }
  end

  # The keys opened to this guest.
  def selected(member)
    member.guest_accesses.map { "#{_1.subject_type}:#{_1.subject_id || 'all'}" }
  end

  private

  def whole(group, type)
    Option.new("#{type}:all", I18n.t("members.guest_access.all.#{group}"), :"all_#{group}")
  end
end
