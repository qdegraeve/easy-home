require "rails_helper"

RSpec.describe TodayItem do
  def occurrence(title, due_at: Time.zone.now, critical: false, watering: false)
    task = instance_double(Task, title:, critical?: critical, watering?: watering)
    instance_double(TaskOccurrence, task:, due_at:)
  end

  def titles(items)
    items.map { |item| item.occurrences.map { |occurrence| occurrence.task.title } }
  end

  it "gives the late ones first, then what must not be missed, the waterings together, the rest" do
    items = described_class.list([
      occurrence("Draps"),
      occurrence("Basilic", watering: true),
      occurrence("Poubelle", critical: true),
      occurrence("Menthe", watering: true),
      occurrence("Filtre", due_at: 2.days.ago),
      occurrence("Cactus", due_at: 1.day.ago, watering: true)
    ])

    expect(titles(items))
      .to eq([ [ "Cactus" ], [ "Filtre" ], [ "Poubelle" ], [ "Basilic", "Menthe" ], [ "Draps" ] ])
    expect(items.map(&:late?)).to eq([ true, true, false, false, false ])
  end

  it "is due on the day of its oldest watering" do
    late = [ occurrence("Basilic", due_at: 1.day.ago, watering: true), occurrence("Ail", due_at: 3.days.ago, watering: true) ]

    expect(described_class.list(late).sole.due_on).to eq(3.days.ago.to_date)
  end
end
