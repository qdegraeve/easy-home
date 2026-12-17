# Catalogue of suggestions (ADR 0016): ready-made tasks described in config/catalogue.yml, their texts in
# config/locales/catalogue.fr.yml. Loaded once; a suggestion is copied into a task when chosen (TaskForm), so that
# changing the catalogue never touches existing tasks.
module Catalogue
  FILE = Rails.root.join("config/catalogue.yml")

  # An immutable suggestion: its key ("bins.yellow"), importance, recurrence ({ "type", "interval", "unit", "month",
  # "day" }), reminder time (minutes after midnight, or nil) and icon (a task of the house without subject: the bins;
  # nil otherwise); its texts come from I18n.
  Suggestion = Data.define(:key, :importance, :recurrence, :reminder_minute, :icon) do
    def title
      I18n.t("catalogue.suggestions.#{key}.title")
    end

    def hint
      I18n.t("catalogue.suggestions.#{key}.hint", default: nil)
    end

    def instructions
      I18n.t("catalogue.suggestions.#{key}.instructions", default: nil)
    end

    def critical?
      importance == "critical"
    end

    # The first date offered: one period from today after the last time (as if just done); a yearly date on its next
    # day; a one-off today; none for weekly fixed dates (the user gives the next collection).
    def first_due_on(today:)
      case recurrence["type"]
      when "once" then today
      when "sliding"
        Recurrence::Sliding.new(interval: recurrence.fetch("interval"), unit: recurrence.fetch("unit"))
          .next_due_at(last_completed_at: today.in_time_zone).to_date
      when "fixed" then next_yearly_date(today) if recurrence["unit"] == "years" && recurrence["month"]
      end
    end

    private

    def next_yearly_date(today)
      date = yearly_date(today.year)
      date < today ? yearly_date(today.year + 1) : date
    end

    # February 29 falls on the 28th the years without one (as Recurrence::Fixed does).
    def yearly_date(year)
      month, day = recurrence.values_at("month", "day")
      Date.valid_date?(year, month, day) ? Date.new(year, month, day) : Date.new(year, month, -1)
    end
  end

  # A kind of equipment: its key ("dishwasher"), icon and suggestion keys; its name comes from I18n.
  Kind = Data.define(:key, :icon, :suggestion_keys) do
    def name
      I18n.t("catalogue.equipment_kinds.#{key}")
    end
  end

  # A kind of practical information: its key ("wifi"), group of the list, icon and whether it has a detail; its texts
  # come from I18n.
  InfoKind = Data.define(:key, :group, :icon, :detail) do
    def name
      I18n.t("catalogue.info_kinds.#{key}.name")
    end

    def value_label
      I18n.t("catalogue.info_kinds.#{key}.value")
    end

    def detail_label
      I18n.t("catalogue.info_kinds.#{key}.detail", default: nil)
    end

    def group_name
      I18n.t("catalogue.info_groups.#{group}")
    end
  end

  # A category of useful addresses: its key ("restaurants") and icon; its name comes from I18n.
  ContactCategory = Data.define(:key, :icon) do
    def name
      I18n.t("catalogue.contact_categories.#{key}")
    end
  end

  class << self
    def info_kinds
      @info_kinds ||= Ractor.make_shareable(
        data.fetch("info_kinds").map do |key, entry|
          InfoKind.new(key:, group: entry.fetch("group"), icon: entry.fetch("icon").to_sym,
                       detail: entry.fetch("detail"))
        end
      )
    end

    def info_kind(key)
      info_kinds.find { |kind| kind.key == key.to_s }
    end

    def info_kind_keys
      info_kinds.map(&:key)
    end

    def contact_categories
      @contact_categories ||= Ractor.make_shareable(
        data.fetch("contact_categories").map do |key, entry|
          ContactCategory.new(key:, icon: entry.fetch("icon").to_sym)
        end
      )
    end

    def contact_category(key)
      contact_categories.find { |category| category.key == key.to_s }
    end

    def contact_category_keys
      contact_categories.map(&:key)
    end

    def equipment_kinds
      @equipment_kinds ||= Ractor.make_shareable(
        data.fetch("equipment_kinds").map do |key, entry|
          Kind.new(key:, icon: entry.fetch("icon").to_sym, suggestion_keys: entry.fetch("suggestions"))
        end
      )
    end

    def equipment_kind(key)
      @equipment_kinds_by_key ||= Ractor.make_shareable(equipment_kinds.index_by(&:key))
      @equipment_kinds_by_key[key.to_s]
    end

    def equipment_kind_keys
      equipment_kinds.map(&:key)
    end

    def suggestion(key)
      suggestions[key.to_s] if key.present?
    end

    # The suggestions of a task of the house, but for those already used (existing_keys).
    def household_suggestions(existing_keys: [])
      without(data.fetch("household_suggestions"), existing_keys)
    end

    # The suggestions for a subject: an equipment's kind, the house when nil; none for a plant (its care comes from
    # its analysis). But for those already used.
    def suggestions_for(subject, existing_keys: [])
      case subject
      when nil then household_suggestions(existing_keys:)
      when Equipment then without(subject.kind_info.suggestion_keys, existing_keys)
      else []
      end
    end

    # Loaded once and deeply frozen: shared safely by the threads of Puma.
    def suggestions
      @suggestions ||= Ractor.make_shareable(
        data.fetch("suggestions").to_h do |key, entry|
          [ key, Suggestion.new(key:, importance: entry.fetch("importance"), recurrence: entry.fetch("recurrence"),
                                reminder_minute: entry["reminder_minute"], icon: entry["icon"]&.to_sym) ]
        end
      )
    end

    private

    def without(keys, existing_keys)
      keys.map { |key| suggestions.fetch(key) }.reject { |suggestion| existing_keys.include?(suggestion.key) }
    end

    def data
      @data ||= Ractor.make_shareable(YAML.safe_load_file(FILE))
    end
  end
end
