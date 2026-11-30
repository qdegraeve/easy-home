# Labels of tasks shared by the lists, the sheet and the forms.
module TasksHelper
  # The rhythm of a task, in words: "Une fois", "Tous les 14 jours", "Tous les 3 mois", "Toutes les 2 semaines, le
  # mardi", "Chaque semaine, le lundi, mercredi et samedi", "Chaque mois, le 15", "Chaque année, le 1er novembre". The
  # day of the month and of the year come from the anchor of fixed dates.
  def rhythm_label(task)
    rule = task.recurrence
    case rule
    when Recurrence::Once then t("tasks.rhythm.once")
    when Recurrence::OnDemand then t("tasks.rhythm.on_demand")
    when Recurrence::Sliding then t("tasks.rhythm.sliding.#{rule.unit}", count: rule.interval)
    when Recurrence::Fixed
      if rule.weeks?
        t("tasks.rhythm.weeks", count: rule.interval, day: weekday_names(rule.weekdays))
      elsif rule.months?
        t("tasks.rhythm.months", count: rule.interval, day: day_of_month(rule.anchor_on))
      else
        t("tasks.rhythm.years", count: rule.interval, date: day_of_year(rule.anchor_on))
      end
    end
  end

  # The form of a new task of a subject (a plant, an equipment), or of the house when nil.
  def new_task_path_for(subject, **params)
    subject ? new_polymorphic_path([ subject, :task ], **params) : new_task_path(**params)
  end

  private

  # "lundi, mercredi et samedi", from ISO weekdays (Monday = 1; day_names starts on Sunday).
  def weekday_names(weekdays)
    weekdays
      .map { |weekday| I18n.t("date.day_names")[weekday % 7] }
      .to_sentence(words_connector: ", ", two_words_connector: " et ", last_word_connector: " et ")
  end

  # "1er novembre", "15 mai".
  def day_of_year(date)
    "#{day_of_month(date)} #{I18n.t('date.month_names')[date.month]}"
  end

  # "1er", "15".
  def day_of_month(date)
    date.day == 1 ? t("tasks.rhythm.first_day") : date.day.to_s
  end
end
