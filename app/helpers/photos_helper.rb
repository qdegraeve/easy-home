# Where the photos of a subject live: the Photos tab of an equipment, the sheet of a task.
module PhotosHelper
  def photos_home_path(subject)
    subject.is_a?(Task) ? task_path(subject) : polymorphic_path(subject, tab: "photos")
  end

  # The name shown for the subject of a photo: a task by its title.
  def photo_subject_name(subject)
    subject.is_a?(Task) ? subject.title : subject.name
  end

  PHOTO_ACTION_CLASS = "group relative inline-grid size-12 place-items-center rounded-full bg-white/10 text-white " \
                       "hover:bg-white/20 focus-visible:outline-2 focus-visible:outline-offset-2 " \
                       "focus-visible:outline-white".freeze

  # The inside of a round action button on a photo: its icon, and its label as a tooltip (on hover, on keyboard focus,
  # and after a tap on a phone). Screen readers read the aria-label of the button instead.
  def photo_action_content(icon_name, label)
    safe_join([
      icon(icon_name, size: 22),
      tag.span(label, aria: { hidden: true },
                      class: "pointer-events-none absolute bottom-full left-1/2 mb-2 -translate-x-1/2 " \
                             "whitespace-nowrap rounded-lg bg-white px-2 py-1 text-xs font-semibold text-ink " \
                             "opacity-0 shadow transition-opacity group-hover:opacity-100 " \
                             "group-focus-visible:opacity-100")
    ])
  end
end
