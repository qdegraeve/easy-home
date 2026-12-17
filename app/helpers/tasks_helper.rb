# Labels of tasks shared by the lists, the sheet and the forms.
module TasksHelper
  # What deleting a task takes away: the photos and comments of a task of an element stay on the element.
  def task_destroy_confirm(task)
    return t("tasks.edit.destroy_confirm", title: task.title) unless task.subject

    t("tasks.edit.destroy_confirm_with_subject", title: task.title, subject: task.subject.name)
  end

  # The rhythm of a task, in words: "Une fois", "Tous les 14 jours", "Tous les 3 mois", "Toutes les 2 semaines, le
  # mardi", "Chaque semaine, le lundi, mercredi et samedi", "Chaque mois, le 15", "Chaque année, le 1er novembre". The
  # day of the month and of the year come from the anchor of fixed dates.
  def rhythm_label(task)
    rule_label(task.recurrence)
  end

  # The same, for a rule (the preview of the form: the rule as typed).
  def rule_label(rule)
    case rule
    when Recurrence::Once then t("tasks.rhythm.once")
    when Recurrence::OnDemand then t("tasks.rhythm.on_demand")
    when Recurrence::Sliding then t("tasks.rhythm.sliding.#{rule.unit}", count: rule.interval)
    when Recurrence::Fixed
      if rule.weeks?
        t("tasks.rhythm.weeks", count: rule.interval, day: weekday_names(rule.weekdays))
      elsif rule.months?
        t("tasks.rhythm.months", count: rule.interval, day: day_of_month(rule.day))
      else
        t("tasks.rhythm.years", count: rule.interval, date: day_of_year(rule.day, rule.anchor_on.month))
      end
    end
  end

  # "sam. 12 déc., lun. 14 déc. et mer. 16 déc.": the next dates of the preview of the form.
  def dates_sentence(dates)
    dates
      .map { |date| l(date, format: :day) }
      .to_sentence(words_connector: ", ", two_words_connector: " et ", last_word_connector: " et ")
  end

  # The form of a new task of a subject (a plant, an equipment), or of the house when nil.
  def new_task_path_for(subject, **params)
    subject ? new_polymorphic_path([ subject, :task ], **params) : new_task_path(**params)
  end

  # "Pour" of a new task (UX review v3): the house, then each equipment, then each plant the user may add a task to,
  # as [label, path of the form for it] by group; the day and the way back follow (?on=, ?return_to=).
  # One check for all: adding a task depends on the role in the household (TaskPolicy#create?), not on the subject;
  # the archived plants, which get no new task, are left out.
  def task_subject_choices(household, **params)
    return {} unless policy(Task.new(household:)).create?

    groups = { t("tasks.new.equipment") => Equipment, t("tasks.new.plants") => Plant }.transform_values do |model|
      scope = policy_scope(model).where(household:)
      scope = scope.active if model == Plant
      scope.order(:name).map { |subject| [ subject.name, new_task_path_for(subject, **params) ] }
    end
    house = [ [ t("tasks.new.house"), new_task_path(**params) ] ]
    { t("tasks.new.house_group") => house, **groups }.reject { |_, choices| choices.empty? }
  end

  # What a "Fait" of another day is about: "Tailler · Citronnier", "Arrosage · Basilic", "Sortir la poubelle jaune".
  def done_menu_what(task)
    return t("tasks.done_menu.what_watering", name: task.subject.name) if task.watering? && task.subject

    task.subject ? t("tasks.done_menu.what_task", title: task.title, name: task.subject.name) : task.title
  end

  # The menu beside the "Fait" of an open occurrence (DoneMenuComponent). place: where it is on the page ("row",
  # "poster"), the same occurrence being shown twice on the home page. params: what "Fait hier" carries besides (from
  # the sheet).
  def occurrence_done_menu(occurrence, place:, params: {})
    DoneMenuComponent.new(
      id: done_menu_id(dom_id(occurrence, place)),
      what: done_menu_what(occurrence.task),
      days: occurrence.done_on_days,
      url: task_occurrence_completion_path(occurrence),
      other_day_url: new_task_occurrence_completion_path(occurrence, **params),
      params:
    )
  end

  # The menu of a task done when needed: any day of the last year it was not done yet; "Fait hier" unless done then.
  def on_demand_done_menu(task, last_done_at:, place:, params: {})
    today = Time.zone.today
    DoneMenuComponent.new(
      id: done_menu_id(dom_id(task, place)),
      what: done_menu_what(task),
      days: (today - Tasks::Complete::MAX_DAYS_AGO)..today,
      url: task_completion_path(task),
      other_day_url: new_task_completion_path(task, **params),
      params:,
      yesterday: last_done_at&.in_time_zone&.to_date != Time.zone.yesterday
    )
  end

  # The menu of the waterings of a line ("Arroser tout"), back to the page of the line (return_to).
  def waterings_done_menu(occurrences, place:, return_to:)
    params = { occurrence_ids: occurrences.map(&:id), return_to: }
    DoneMenuComponent.new(
      id: done_menu_id("#{place}_waterings"),
      what: t("tasks.done_menu.waterings", count: occurrences.size),
      days: TaskOccurrence.done_on_days_of(occurrences),
      url: task_occurrences_batch_completion_path,
      other_day_url: new_task_occurrences_batch_completion_path(**params),
      params:
    )
  end

  private

  # The id of a "Fait" menu: in the dialog (a frame request), apart from the same rows on the page behind it.
  def done_menu_id(key)
    [ ("modal" if turbo_frame_request?), key, "done_menu" ].compact.join("_")
  end

  # "lundi, mercredi et samedi", from ISO weekdays (Monday = 1; day_names starts on Sunday).
  def weekday_names(weekdays)
    weekdays
      .map { |weekday| I18n.t("date.day_names")[weekday % 7] }
      .to_sentence(words_connector: ", ", two_words_connector: " et ", last_word_connector: " et ")
  end

  # "1er novembre", "15 mai".
  def day_of_year(day, month)
    "#{day_of_month(day)} #{I18n.t('date.month_names')[month]}"
  end

  # "1er", "15".
  def day_of_month(day)
    day == 1 ? t("tasks.rhythm.first_day") : day.to_s
  end
end
