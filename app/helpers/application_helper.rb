module ApplicationHelper
  # Line icon (see IconComponent): icon(:droplet), icon(:cloud_sun, class: "text-muted").
  def icon(name, **options)
    render(IconComponent.new(name, **options))
  end

  # Sets the page <title>, which the Hotwire Native shell shows in its top bar, and returns the text for the <h1>.
  def page_title(text)
    content_for(:title, text)
    text
  end

  EXPOSURE_ICONS = { "full_sun" => :sun, "partial_shade" => :cloud_sun, "shade" => :cloud }.freeze
  HEALTH_ICONS = {
    "ok" => [ :circle_check, "text-action" ],
    "watch" => [ :eye, "text-warn" ],
    "act" => [ :triangle_alert, "text-alert" ]
  }.freeze

  # Exposure of a location, with its icon: "☼ Plein soleil".
  def exposure_label(exposure)
    safe_join([ icon(EXPOSURE_ICONS.fetch(exposure.to_s), size: 16), t("locations.exposures.#{exposure}") ], " ")
  end

  # A place recorded on an analysis (Plant#place): "mi-ombre, abrité du vent", "sans emplacement".
  def place_label(place)
    return t("places.none") unless place["exposure"]

    exposure = t("locations.exposures.#{place['exposure']}").downcase
    shelter = t(place["sheltered"] ? "places.sheltered" : "places.exposed")
    "#{exposure}, #{shelter}"
  end

  # Colors of a domain tile (ADR 0022, palette "Abricot"): its icon on its soft background. Full class names, so that
  # Tailwind finds them.
  DOMAIN_TILES = {
    plants: "bg-plants-soft text-plants",
    house: "bg-waste-soft text-waste",
    pool: "bg-pool-soft text-pool",
    pets: "bg-pets-soft text-pets",
    gear: "bg-gear-soft text-gear",
    infos: "bg-infos-soft text-infos",
    action: "bg-action-soft text-action",
    alert: "bg-alert-soft text-alert",
    neutral: "bg-subtle text-muted"
  }.freeze

  # The rounded square in front of a row: domain_tile(:sprout, :plants).
  def domain_tile(icon_name, domain = :neutral, size: :md)
    tag.span(
      icon(icon_name, size: size == :lg ? 28 : 20),
      class: [
        size == :lg ? "size-14 rounded-3xl" : "size-10 rounded-[14px]",
        "grid shrink-0 place-items-center",
        DOMAIN_TILES.fetch(domain)
      ]
    )
  end

  # A person's color, always the same for them (from the id: nothing stored). White text keeps 4.5:1 on each.
  AVATAR_COLORS = %w[bg-action bg-alert bg-gear bg-plants bg-infos bg-waste].freeze

  # A round avatar: the initial of a user on their color (UX review v3, "on y voit les gens").
  def avatar(user, size: :md)
    tag.span(
      user.display_name.first.upcase,
      class: [
        size == :sm ? "size-6 text-xs" : "size-10 text-base",
        "grid shrink-0 place-items-center rounded-full font-title font-extrabold text-white",
        AVATAR_COLORS[user.id % AVATAR_COLORS.size]
      ],
      aria: { hidden: true }
    )
  end

  # A path of this app to come back to (?return_to=), never another site: nil otherwise. No backslash, space nor
  # control character either: a browser drops a tab or a line feed, "/\t/evil.example" would lead to //evil.example.
  def safe_return_path(path)
    path = path.to_s
    path if path.start_with?("/") && !path.start_with?("//") && !path.match?(/[\\\x00-\x20\x7f]/)
  end

  # The icon of an element, by what a task is about (UX review v3, "Organisation en trois onglets"): a drop for a
  # watering, the icon of its suggestion (a bin for the bins of the catalogue), a sprout for a plant, its own icon for
  # an equipment, else the house.
  def task_icon(task)
    return :droplet if task.watering?

    suggestion_icon = Catalogue.suggestion(task.suggestion_key)&.icon
    return suggestion_icon if suggestion_icon

    case task.subject
    when nil then :house
    when Plant then :sprout
    else task.subject.try(:icon) || :wrench
    end
  end

  # The tile in front of a task row: its icon in the color of its domain (the same as its chip in the agenda), and a
  # small red mark when it must not be missed, so that the domain stays readable. domain: :neutral for a row greyed
  # out (missed, postponed).
  def task_tile(task, domain: task_domain(task), icon_name: task_icon(task))
    tile = domain_tile(icon_name, domain)
    return tile unless task.critical?

    mark = tag.span(
      icon(:triangle_alert, size: 10, label: t("tasks.critical_mark")),
      class: "absolute -right-1 -top-1 grid size-4 place-items-center rounded-full bg-alert text-white " \
             "ring-2 ring-surface"
    )
    tag.span(tile + mark, class: "relative shrink-0")
  end

  # The domain of a task, for its tile: the house itself, a plant, a pool or another equipment.
  def task_domain(task)
    case task.subject
    when Plant then :plants
    when Equipment then equipment_domain(task.subject)
    else :house
    end
  end

  def equipment_domain(equipment)
    equipment.kind == "pool" ? :pool : :gear
  end

  # Section heading content: an icon then the text.
  def heading_with_icon(name, text, icon_class: "text-muted")
    safe_join([ icon(name, class: icon_class), text ], " ")
  end

  BUTTON_VARIANTS = {
    primary: "bg-action font-semibold text-white hover:bg-action-strong active:bg-action-strong",
    secondary: "bg-action-soft font-semibold text-action-strong hover:bg-subtle active:bg-subtle",
    tertiary: "font-semibold text-action hover:bg-subtle active:bg-subtle",
    danger: "font-semibold text-alert hover:bg-alert-soft active:bg-alert-soft",
    # On the dark photo viewer: white text, the danger tone is carried by the confirmation.
    on_dark: "font-semibold text-white/90 hover:bg-white/10 focus-visible:outline-2 focus-visible:outline-offset-2 " \
             "focus-visible:outline-white"
  }.freeze

  # Classes of a button or a link styled as one (UX review, "Bouton"): 48 px high, one action color.
  # Destructive actions use :danger, always behind a confirmation.
  # block: as wide as the column on a phone, its own size on a computer (where a whole-width button reads as a bar).
  def button_class(variant = :primary, block: false)
    class_names(
      "inline-flex min-h-12 items-center justify-center gap-2 rounded-full px-5 text-sm",
      BUTTON_VARIANTS.fetch(variant),
      "w-full md:w-auto md:self-start": block
    )
  end

  # Small secondary action next to a row (edit, delete, cancel): small text, but a 44 px touch target.
  def small_action_class(tone = :muted)
    color = if tone == :danger
      "text-alert hover:bg-alert-soft active:bg-alert-soft"
    else
      "text-muted hover:bg-subtle active:bg-subtle"
    end
    "inline-flex min-h-11 items-center rounded-xl px-2 text-sm #{color}"
  end

  # "Basilic, Citronnier et Menthe", or "Basilic, Citronnier et 2 autres" past three names: a sentence stays short.
  def names_sentence(names)
    shown = names.size > 3 ? names.first(2) + [ t("names_sentence.others", count: names.size - 2) ] : names
    shown.to_sentence(words_connector: ", ", two_words_connector: " et ", last_word_connector: " et ")
  end

  # Round "done" button of a list row (design review): an empty circle, an action still to do, that fills on press
  # and while the request is sent (Turbo disables the button), never filled at rest, which would read as "done".
  def done_button_class
    "grid size-11 shrink-0 place-items-center rounded-full border-2 border-action bg-surface text-action " \
      "hover:bg-action-soft active:bg-action active:text-white disabled:bg-action disabled:text-white"
  end

  # A <summary> that folds a list (design review): no browser triangle, a chevron that turns when open (the parent
  # <details> carries `group/fold`, a named group, so that other groups do not mix). Used with `summary_chevron`.
  def summary_class
    "-mx-1 flex min-h-11 cursor-pointer list-none items-center gap-1.5 rounded-xl px-1 py-2 font-semibold " \
      "[&::-webkit-details-marker]:hidden"
  end

  def summary_chevron
    icon(
      :chevron_down,
      size: 16,
      class: "text-muted transition-transform group-open/fold:rotate-180 motion-reduce:transition-none"
    )
  end

  # Small action of a row, like "Reporter" or a proposal of an analysis: a bordered pill, so it reads as a button and
  # not as a date, inside a 44 px touch target (the inner span carries the pill; a named group, so that an outer
  # group never lights it up). Accepted, the same pill filled, with a check.
  def chip_class
    "group/chip inline-flex min-h-11 shrink-0 items-center"
  end

  def chip_inner_class
    "inline-flex h-8 items-center gap-1 whitespace-nowrap rounded-full border border-field px-3 text-sm font-medium " \
      "text-ink group-hover/chip:bg-subtle group-active/chip:bg-subtle"
  end

  def accepted_chip_class
    "inline-flex h-8 items-center gap-1 whitespace-nowrap rounded-full bg-action-soft px-3 text-sm font-medium " \
      "text-action"
  end

  SECTIONS = {
    tasks: %w[home today/waterings history],
    agenda: %w[agenda_weeks agenda_months agenda_days agenda_late],
    shopping: %w[
      shopping_items shopping_items/checks shopping_items/placements shopping_items/quantities shopping_clearances stores
    ],
    house: %w[
      house house_tasks tasks equipment equipments/suggestions plants plants/photos plants/analyses
      plants/analysis_questions households locations household_infos subject_photos
    ]
  }.freeze

  # The web tab bar is shown once signed in with a household (not on the sign-in pages, nor on the first household
  # form), in the browser only: the Android app has native tabs (MainTabs.kt).
  def show_tabs?
    return @show_tabs if defined?(@show_tabs)

    @show_tabs = !hotwire_native_app? && authenticated? && Current.user.present? && policy_scope(Household).exists?
  end

  # A row of a form (desktop mockups): the label above its field on a phone; on a computer, the label in a column of
  # its own on the left and the rest (field, help) in one element on the right, rows separated by a hairline. A
  # fieldset works too: its legend floats (form_label_class), which makes it a row's first cell.
  def form_row_class(first: false)
    class_names(
      "md:grid md:grid-cols-[11rem_minmax(0,1fr)] md:items-start md:gap-x-4 md:py-3.5",
      "md:border-t md:border-line": !first
    )
  end

  def form_label_class
    "block text-sm font-semibold md:float-left md:pt-2.5"
  end

  # A row of the Maison inventory (house/inventory): on a computer, the one whose list is open beside it is marked.
  def inventory_row_class(current)
    class_names(
      "flex min-h-14 items-center gap-3 px-3 py-2",
      "bg-action-soft shadow-[inset_3px_0_0_var(--color-action)]": current
    )
  end

  # A part of a sheet (plant, equipment): on a phone, only that of the current tab; on a computer, which has no
  # tabs, all of them.
  def sheet_part_class(current)
    class_names("space-y-6", "hidden lg:block": !current)
  end

  # The parts of a sheet to render: in the Android app, only that of the current tab, as a hidden part would still
  # send its native buttons (bridge--button); in a browser, all of them, a computer showing them together.
  def sheet_parts(parts, current)
    hotwire_native_app? ? [ current ] : parts
  end

  # A link of the tab bar: a tab at the bottom of a phone, a row of the sidebar on a computer.
  def tab_link_class(current)
    class_names(
      "flex min-h-14 flex-1 flex-col items-center justify-center gap-0.5 text-xs md:min-h-11 md:flex-none md:flex-row",
      "md:justify-start md:gap-3 md:rounded-xl md:px-3 md:text-sm",
      "font-semibold text-action md:bg-action-soft md:text-action-strong": current,
      "text-muted hover:text-ink md:hover:bg-subtle": !current
    )
  end

  # Section of the tab bar the current page belongs to (nil for the settings, lit in the sidebar on a computer).
  def current_tab
    return if controller_path == "households" && action_name.in?(%w[index new create])

    SECTIONS.find { |_, paths| paths.include?(controller_path) }&.first
  end

  # "← …" link at the top of a page, for the browser only: in the Android app, the native top bar and the system
  # back already go back, and a web link would push a new screen instead of going back.
  # "← Citronnier" to the subject of a task, or "← Tâches de la maison" for a task of the house (web only).
  def task_back_link(subject)
    return back_link_to(t("shared.back_to", name: subject.name), subject) if subject

    back_link_to(t("tasks.back_house"), house_tasks_path)
  end

  def back_link_to(text, url)
    # data-back-link: hidden in Maison in columns, where the breadcrumb leads back (application.tailwind.css).
    link_to(text, url, class: "text-sm text-muted underline", data: { "back-link": true }) unless hotwire_native_app?
  end

  # Form data for a confirmed action: the message, the label of the confirm button (the action itself, not
  # "confirm"), and the danger tone for destructive actions. Read by app/javascript/lib/confirm_dialog.js.
  def confirm_data(message, button:, cancel: nil, danger: false)
    {
      turbo_confirm: message,
      confirm_button: button,
      confirm_cancel: cancel,
      confirm_tone: ("danger" if danger)
    }.compact
  end
end
