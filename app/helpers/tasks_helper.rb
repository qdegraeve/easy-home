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

  private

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

  # The days "Fait un autre jour" offers for an occurrence (Tasks::Complete checks them again): up to today, within a
  # year, after the last completion and the last postponement; from the evening before its date for a task done on
  # its day; before the next date for a caught up miss.
  def done_on_days(occurrence, last_done_at)
    task = occurrence.task
    today = Time.zone.today
    last_postponed_at = task.occurrences.postponed.maximum(:completed_at)&.in_time_zone
    first = [
      today - Tasks::Complete::MAX_DAYS_AGO,
      last_done_at&.in_time_zone&.to_date&.next_day,
      last_postponed_at&.to_date&.next_day,
      (occurrence.due_at.to_date.prev_day if task.done_on_its_day?)
    ].compact.max
    next_due_at = task.pending_occurrence&.due_at if occurrence.missed?
    last = next_due_at ? [ today, next_due_at.to_date.prev_day ].min : today
    first..last
  end
end
