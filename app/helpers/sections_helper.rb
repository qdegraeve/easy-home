# The sections of the app (Section): where each leads, which one a page belongs to, and the banner of a page.
module SectionsHelper
  # Section of a page, by its controller; Réglages for the others (the account, the members…).
  CONTROLLERS = {
    today: [ "home", "today/waterings", "history" ],
    agenda: [ "agenda_weeks", "agenda_months", "agenda_days", "agenda_late" ],
    plants: [ "plants", "plants/analyses", "plants/analysis_questions", "locations" ],
    shopping: [ "shopping_items", "stores" ],
    equipment: [ "equipment", "equipments/suggestions" ],
    house: [ "house", "house_tasks", "tasks", "photos", "comments" ],
    infos: [ "household_infos" ],
    addresses: [ "contacts" ],
    kitchen: [ "recipes" ]
  }.freeze

  def section_path(section)
    {
      today: today_path,
      agenda: agenda_path,
      plants: plants_path,
      shopping: shopping_items_path,
      equipment: equipment_index_path,
      house: house_tasks_path,
      infos: household_infos_path,
      addresses: contacts_path,
      kitchen: recipes_path,
      settings: settings_path
    }.fetch(section.key)
  end

  def section_name(section)
    t("sections.#{section.key}")
  end

  # What the user sees: not the shopping list of a guest it is not given to, nor the infos, which guests never see;
  # the recipes whenever a household of the community opens its kitchen, and the addresses whenever the user lives in
  # one, whichever is active; nor the plants or the equipment of a guest to whom none is opened, which would look
  # empty by mistake.
  def visible_sections
    household = current_household
    Section.all.select do |section|
      case section.key
      when :plants then any_opened?(Plant, household)
      when :equipment then any_opened?(Equipment, household)
      when :shopping then policy(ShoppingItem.new(household:)).index?
      when :kitchen then policy(Recipe).index?
      when :addresses then policy(Contact).index?
      when :infos then policy(household).manage?
      else true
      end
    end
  end

  # Where a switch of household lands: the root of the section it was asked from (return_to, given by the household
  # line), if that section is visible for the household now active, else Aujourd'hui. The wall stays the wall, and so
  # does no (or an unsafe) return_to, as from Réglages → Mes foyers. Another page (Réglages) lands on Aujourd'hui.
  def section_landing_path(return_to)
    path = safe_return_path(return_to)
    return root_path unless path

    controller = Rails.application.routes.recognize_path(path.split(/[?#]/).first)[:controller]
    return root_path if controller == "wall"

    key, = CONTROLLERS.find { |_, controllers| controllers.include?(controller) }
    section = visible_sections.find { |visible| visible.key == key }
    section ? section_path(section) : today_path
  rescue ActionController::RoutingError
    today_path
  end

  # The line "LA CASE ▾" above the title of a banner, or the wall: for the sections of a place (not those of research,
  # nor Réglages), once the account has several households. Nothing for one household. The switch comes back to the
  # root of the section (return_to), not to the page: a task of a plant is not in the other household.
  def household_line(section, return_to: section_path(section))
    return if section.across_households || section.key == :settings
    return unless current_household && several_households?

    render(HouseholdLineComponent.new(name: current_household.name, return_to:))
  end

  def several_households?
    return @several_households if defined?(@several_households)

    @several_households = policy_scope(Household).many?
  end

  # A section always for who manages the household or lives in it; for a guest, when something in it is opened to them.
  def any_opened?(model, household)
    policy(household).manage? || policy_scope(model).exists?(household:)
  end

  # A task, its photos and its comments belong to the section of what they are about.
  def current_section
    subject = @task || @subject
    subject = subject.subject if subject.is_a?(Task)
    return Section.find(:plants) if subject.is_a?(Plant)
    return Section.find(:equipment) if subject.is_a?(Equipment)

    key, = CONTROLLERS.find { |_, controllers| controllers.include?(controller_path) }
    Section.find(key || :settings)
  end

  # The banner at the top of the page, in the ink of its section: its title (also the <title>), the page above it
  # (back: [ "← Plantes", plants_path ]), the buttons on the right (actions: pieces of HTML).
  def page_banner(title, back: nil, actions: [])
    content_for(:banner) do
      render(
        Ui::BannerComponent.new(
          title: page_title(title),
          ink: current_section.ink,
          home_url: (root_path if show_rail?),
          home_label: t("sections.wall"),
          back_label: back&.first,
          back_url: back&.last
        )
      ) do |banner|
        line = household_line(current_section)
        banner.with_household_line { line } if line
        actions.compact_blank.each { |action| banner.with_action { action } }
      end
    end
  end

  # Back from a task: to its subject ("← Citronnier"), or to the tasks of the house.
  def task_back(subject)
    return [ t("shared.back_to", name: subject.name), polymorphic_path(subject) ] if subject

    [ t("tasks.back_house"), house_tasks_path ]
  end

  # "Ajouter une tâche" in the banner, coming back to return_to; nothing for whom may not (a guest).
  def add_task_action(return_to)
    return unless policy(Task.new(household: current_household)).create?

    add_action(t("shared.add_task.title"), new_task_path(return_to:), id: "add-task")
  end

  # The wall is the whole screen, the sections beside every other page on a computer (RailComponent): once signed in
  # with a household, so neither on the sign-in pages nor on the form of the first household.
  def wall?
    controller_path == "wall"
  end

  # A page that takes the whole screen, without rail nor banner (the cooking mode): it says so with content_for.
  def full_screen?
    content_for?(:full_screen)
  end

  def show_rail?
    !wall? && !full_screen? && authenticated? && current_household.present?
  end

  # What the movement from a page to the next reads (lib/page_transitions.js; in the Android app,
  # bridge/poster_controller.js): the section of the page, or the wall.
  def page_transition_attributes
    data = { controller: "bridge--poster", action: "click->bridge--poster#open" }
    if wall?
      data[:page_section] = "wall"
    elsif show_rail?
      data.merge!(page_section: current_section.key, page_ink: current_section.ink)
    end
    { data: }
  end

  # The "+" of a banner: the plus alone on a phone, with its text on a computer.
  def add_action(text, url, **attributes)
    render(
      Ui::ButtonComponent.new(
        variant: :on_ink,
        href: url,
        title: text,
        aria: { label: text },
        class: "max-md:w-12 max-md:px-0",
        data: { turbo_prefetch: false },
        **attributes
      )
    ) do
      safe_join([ icon(:plus, size: 24), tag.span(text, class: "hidden md:inline") ])
    end
  end

  # The place of a poster on the wall, on a phone then on a computer (Wall::Layout).
  WALL_PLACE_CLASS = "col-(--column) row-(--row) md:col-(--column-md) md:row-(--row-md)".freeze

  def wall_place_style(small, large)
    {
      "--column" => "#{small.x + 1} / span #{small.width}",
      "--row" => "#{small.y + 1} / span #{small.height}",
      "--column-md" => "#{large.x + 1} / span #{large.width}",
      "--row-md" => "#{large.y + 1} / span #{large.height}"
    }.map { |name, value| "#{name}: #{value}" }.join("; ")
  end
end
