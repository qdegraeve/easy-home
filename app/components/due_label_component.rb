# Due date relative to today: "due yesterday", "today", "tomorrow", "in 4 days", "in 3 months", "in 2 years" (French
# labels from I18n).
# Calm by design (UX review): a late task is not shown in red, it is still in the list of today. Red is kept for the
# tasks that must not be missed (critical), on their day and once late.
class DueLabelComponent < ApplicationComponent
  # From two months on, the date reads in months ("dans 3 mois"), then in years ("dans 2 ans").
  LONG_DAYS = 60

  # plain: without any tone, on a poster, which has its own.
  def initialize(due_at:, critical: false, plain: false)
    @days = (due_at.to_date - Time.zone.today).to_i
    @critical = critical
    @plain = plain
  end

  def call
    content_tag(:span, label, class: tone)
  end

  private

  attr_reader :days, :critical

  def tone
    return if @plain
    return "font-extrabold text-alert" if critical && days <= 0

    "font-extrabold text-ink" if days.zero?
  end

  def label
    case days
    when ...0 then t("due_label.overdue", count: -days)
    when 0 then t("due_label.today")
    when 1 then t("due_label.tomorrow")
    when 2...LONG_DAYS then t("due_label.later", count: days)
    when LONG_DAYS...365 then t("due_label.later_months", count: (days / 30.44).round)
    else t("due_label.later_years", count: (days / 365.25).round)
    end
  end
end
