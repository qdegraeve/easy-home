require "rails_helper"

RSpec.describe TaskListComponent, type: :component do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 10:00")) { example.run } }

  let(:household) { create(:household) }

  def due_watering(name, location: nil)
    plant = create(
      :plant,
      :watered,
      household:,
      name:,
      location:,
      interval_days: 3,
      last_watered_at: Time.zone.parse("2026-11-13 08:00")
    )
    plant.watering_task.pending_occurrence
  end

  it "puts all the waterings on one line, counted by location, and keeps the other tasks apart" do
    terrace = create(:location, household:, name: "Terrasse")
    occurrences = [
      due_watering("Basilic", location: terrace),
      due_watering("Menthe", location: terrace),
      due_watering("Aloe")
    ]
    pruning = create(
      :task,
      household:,
      subject: occurrences.first.task.subject,
      title: "Tailler",
      template_key: nil,
      recurrence_type: :once,
      recurrence_config: { "due_on" => "2026-11-16" }
    )
    occurrences << pruning.occurrences.create!(due_at: Date.new(2026, 11, 16).in_time_zone)

    render_inline(described_class.new(occurrences:, title: "Aujourd'hui", id: "today"))

    expect(page.all("li").size).to eq(2)
    expect(page).to have_text("Terrasse\u00A0: 2 · sans emplacement\u00A0: 1")
    expect(page).to have_button("Tout arroser : 3 plantes")
    expect(page).to have_button("Marquer comme fait : Tailler (Basilic)")
    # The gesture first, then the plant; the whole text opens the task sheet, a watering leads to its plant.
    expect(page).to have_link(text: /\A\s*Tailler\s+Basilic · aujourd'hui/, href: "/tasks/#{pruning.id}")
  end

  it "shows a task of the house with no detail, its sheet a tap away, and the book when it says how to do it" do
    bins = create(:task, household:, subject: nil, title: "Poubelle jaune", template_key: nil, recurrence_type: :once,
                         recurrence_config: { "due_on" => "2026-11-16" }, instructions: "Bac devant le portail.")
    occurrence = bins.occurrences.create!(due_at: Date.new(2026, 11, 16).in_time_zone)

    render_inline(described_class.new(occurrences: [ occurrence ], title: "Aujourd'hui", id: "today"))

    expect(page).to have_link(text: /\A\s*Poubelle jaune\s+aujourd'hui\s*\z/, href: "/tasks/#{bins.id}")
    expect(page).to have_css("svg[aria-label='Comment faire disponible']")
  end

  it "keeps a single watering on its own line, with the plant's name" do
    render_inline(described_class.new(occurrences: [ due_watering("Aloe") ], title: "Aujourd'hui", id: "today"))

    expect(page).to have_button("J'ai arrosé : Aloe")
    expect(page).to have_no_text("Tout arroser")
  end

  it "shows the empty state when there is nothing" do
    render_inline(described_class.new(occurrences: [], title: "Aujourd'hui", id: "today", empty: "Rien à faire."))

    expect(page).to have_text("Rien à faire.")
  end

  it "puts the tasks that must not be missed first, marked in red" do
    occurrences = [ due_watering("Basilic"), due_watering("Menthe") ]
    plant = occurrences.first.task.subject
    treatment = create(:task, household:, subject: plant, title: "Traitement", template_key: nil, importance: :critical,
                              recurrence_type: :once, recurrence_config: { "due_on" => "2026-11-16" })
    occurrences << treatment.occurrences.create!(due_at: Date.new(2026, 11, 16).in_time_zone)

    render_inline(described_class.new(occurrences:, title: "À faire", id: "due"))

    rows = page.all("li")
    expect(rows.first).to have_text("Traitement")
    expect(rows.first).to have_css(".text-alert", text: "aujourd'hui")
    expect(rows.last).to have_text("Arroser")
  end

  it "says the reminder time of a task of the house due today, not of a late one" do
    today_task = create(:task, household:, subject: nil, title: "Sortir la poubelle", template_key: nil,
                               reminder_minute: 19 * 60)
    late_task = create(:task, household:, subject: nil, title: "Aérer", template_key: nil, reminder_minute: 19 * 60)
    occurrences = [
      today_task.occurrences.create!(due_at: Date.new(2026, 11, 16).in_time_zone),
      late_task.occurrences.create!(due_at: Date.new(2026, 11, 14).in_time_zone)
    ]

    render_inline(described_class.new(occurrences:, title: "Aujourd'hui", id: "today"))

    expect(page).to have_link(text: /Sortir la poubelle\s+ce soir 19 h · aujourd'hui/)
    expect(page).to have_link(text: /\A\s*Aérer\s+prévu il y a 2 j\s*\z/)
  end

  it "marks a task of an equipment on the ink of the equipment" do
    pool = create(:equipment, household:, kind: "pool", name: "Piscine")
    task = create(:task, household:, subject: pool, title: "Mesurer le pH", template_key: nil)
    occurrence = task.occurrences.create!(due_at: Date.new(2026, 11, 16).in_time_zone)

    render_inline(described_class.new(occurrences: [ occurrence ], title: "Aujourd'hui", id: "today"))

    expect(page).to have_css("span[data-ink=sky]")
    expect(page).to have_link(text: /Mesurer le pH\s+Piscine · aujourd'hui/)
  end
end
