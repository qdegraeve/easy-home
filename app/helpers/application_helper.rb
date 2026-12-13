module ApplicationHelper
  # Line icon (see IconComponent): icon(:droplet), icon(:cloud_sun, class: "text-muted").
  def icon(name, **options)
    render(IconComponent.new(name, **options))
  end

  THEMES = [ "auto", "day", "night" ].freeze

  # Day or night, as chosen on this phone in the settings (theme_controller.js writes the cookie).
  def theme
    THEMES.find { |name| name == cookies[:theme] } || THEMES.first
  end

  # Sets the page <title> and returns the text for the <h1>.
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

  # The square in front of a row: domain_tile(:sprout, :plants).
  def domain_tile(icon_name, domain = :neutral, size: :md)
    tag.span(
      icon(icon_name, size: size == :lg ? 28 : 20),
      class: [
        size == :lg ? "size-14" : "size-12",
        "grid shrink-0 place-items-center",
        DOMAIN_TILES.fetch(domain)
      ]
    )
  end

  # A person's ink (Ui::Inks), always the same for them (from the id: nothing stored).
  AVATAR_INKS = [ :yellow, :green, :pink, :sky, :orange, :lilac ].freeze

  # A round avatar: the initial of a user on their color (UX review v3, "on y voit les gens").
  def avatar(user, size: :md)
    tag.span(
      user.display_name.first.upcase,
      class: [
        size == :sm ? "size-6 text-xs" : "size-10 text-base",
        "grid shrink-0 place-items-center rounded-full border-2 border-(--ink-edge) bg-(--ink-background) " \
        "font-title font-extrabold text-(--ink-text)"
      ],
      data: { ink: AVATAR_INKS[user.id % AVATAR_INKS.size] },
      aria: { hidden: true }
    )
  end

  # A path of this app to come back to (?return_to=), never another site: nil otherwise. No backslash, space nor
  # control character either: a browser drops a tab or a line feed, "/\t/evil.example" would lead to //evil.example.
  # The page a dialog was opened over (its frame request comes from there), to come back to; fallback otherwise.
  def page_behind_dialog(fallback)
    return fallback unless request.headers["Turbo-Frame"] && request.referer

    safe_return_path(URI(request.referer).request_uri) || fallback
  rescue URI::InvalidURIError
    fallback
  end

  def safe_return_path(path)
    path = path.to_s
    path if path.start_with?("/") && !path.start_with?("//") && !path.match?(/[\\\x00-\x20\x7f]/)
  end

  # The tile in front of a task row: the tile of its plant or equipment (its photo, else its drawing), the task has
  # none of its own; a task about nothing draws its title on the ink of the house. domain: :neutral for a row greyed
  # out (missed, postponed): the cream ink, the tile of an element faded. A small red mark when it must not be missed,
  # so that the tile stays readable.
  def task_tile(task, domain: task_domain(task), by_rain: false)
    tile = if by_rain
      domain_tile(:cloud_rain, :action)
    elsif task.subject && domain == :neutral
      tag.span(subject_tile(task.subject), class: "shrink-0 opacity-50 grayscale")
    elsif task.subject
      subject_tile(task.subject)
    else
      render(Ui::TileComponent.new(ink: DOMAIN_INKS.fetch(domain), text: task.title))
    end
    return tile unless task.critical?

    mark = tag.span(
      icon(:triangle_alert, size: 10, label: t("tasks.critical_mark")),
      class: "absolute -right-1 -top-1 grid size-4 place-items-center rounded-full bg-danger text-white " \
             "ring-2 ring-surface"
    )
    tag.span(tile + mark, class: "relative shrink-0")
  end

  DOMAIN_INKS = { plants: :green, house: :lilac, pool: :sky, gear: :sky, neutral: :cream }.freeze

  def task_ink(task)
    DOMAIN_INKS.fetch(task_domain(task))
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

  # The tile of a plant or an equipment, as in its own list.
  def subject_tile(subject)
    case subject
    when Plant then plant_thumbnail(subject)
    when Equipment then equipment_tile(subject)
    end
  end

  # The tile of an equipment: its face (its latest photo), else the drawing of its kind.
  def equipment_tile(equipment)
    face = equipment.face
    render(Ui::TileComponent.new(ink: :sky, text: equipment.kind_info.name)) do |tile|
      tile.with_photo { tile_photo(face) } if face
    end
  end

  # The photo of a tile, decorative: the name of its plant or equipment follows it.
  def tile_photo(photo)
    image_tag(
      photo.image.variant(:thumb),
      alt: "",
      width: 48,
      height: 48,
      loading: "lazy",
      decoding: "async",
      "aria-hidden": "true"
    )
  end

  # Section heading content: an icon then the text.
  def heading_with_icon(name, text, icon_class: "text-muted")
    safe_join([ icon(name, class: icon_class), text ], " ")
  end

  BUTTON_VARIANTS = {
    primary: "bg-ink text-paper",
    secondary: "border-[2.5px] border-current text-ink",
    tertiary: "text-ink underline underline-offset-4",
    danger: "bg-danger text-white"
  }.freeze

  # Classes of a button or a link styled as one: 48 px high. New pages use Ui::ButtonComponent instead.
  # Destructive actions use :danger, always behind a confirmation.
  # block: as wide as the column on a phone, its own size on a computer (where a whole-width button reads as a bar).
  def button_class(variant = :primary, block: false)
    class_names(
      "inline-flex min-h-12 items-center justify-center gap-2 rounded-full px-5 font-extrabold active:opacity-80",
      BUTTON_VARIANTS.fetch(variant),
      "w-full md:w-auto md:self-start": block
    )
  end

  # "Annuler" in a toast.
  def undo_class
    "-my-2 -mr-2 inline-flex min-h-11 shrink-0 items-center rounded-full px-3 font-extrabold underline " \
      "underline-offset-4 hover:bg-current/10"
  end

  # Small secondary action next to a row (edit, delete, cancel): small text, but a 44 px touch target.
  def small_action_class(tone = :muted)
    class_names(
      "inline-flex min-h-11 items-center text-[15px] font-extrabold underline underline-offset-4",
      "text-alert": tone == :danger
    )
  end

  # "Basilic, Citronnier et Menthe", or "Basilic, Citronnier et 2 autres" past three names: a sentence stays short.
  def names_sentence(names)
    shown = names.size > 3 ? names.first(2) + [ t("names_sentence.others", count: names.size - 2) ] : names
    shown.to_sentence(words_connector: ", ", two_words_connector: " et ", last_word_connector: " et ")
  end

  # A <summary> that folds a list (design review): no browser triangle, a chevron that turns when open (the parent
  # <details> carries `group/fold`, a named group, so that other groups do not mix). Used with `summary_chevron`.
  def summary_class
    "-mx-1 flex min-h-11 cursor-pointer list-none items-center gap-1.5 px-1 py-2 font-extrabold " \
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
    "inline-flex min-h-10 items-center gap-1 whitespace-nowrap rounded-full bg-subtle px-4 text-[15px] " \
      "font-extrabold text-ink group-active/chip:opacity-80"
  end

  def accepted_chip_class
    "inline-flex min-h-10 items-center gap-1 whitespace-nowrap rounded-full bg-ink px-4 text-[15px] font-extrabold " \
      "text-paper"
  end

  # A row of a form (desktop mockups): the label above its field on a phone; on a computer, the label in a column of
  # its own on the left and the rest (field, help) in one element on the right, rows separated by a hairline. A
  # fieldset works too: its legend floats (form_label_class), which makes it a row's first cell.
  def form_row_class(first: false)
    class_names(
      "md:grid md:grid-cols-[11rem_minmax(0,1fr)] md:items-start md:gap-x-4 md:py-3.5",
      "md:border-t-2 md:border-subtle": !first
    )
  end

  def form_label_class
    "block font-extrabold md:float-left md:pt-2.5"
  end

  # A row of the list beside a sheet, on a computer (Ui::SplitComponent): the one shown is marked.
  def inventory_row_class(current)
    class_names(
      "flex min-h-14 items-center gap-3 px-3 py-2",
      "bg-subtle shadow-[inset_4px_0_0_var(--color-ink)]": current
    )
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
