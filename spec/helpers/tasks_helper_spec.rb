require "rails_helper"

RSpec.describe TasksHelper, type: :helper do
  describe "#rhythm_label" do
    def label(config)
      helper.rhythm_label(build_stubbed(:task, recurrence_type: "fixed", recurrence_config: config))
    end

    it "says the days of the week, the day of the month or of the year of fixed dates" do
      expect(label("anchor_on" => "2026-12-01", "interval" => 2, "unit" => "weeks"))
        .to eq("Toutes les 2 semaines, le mardi")
      expect(label("anchor_on" => "2026-11-30", "interval" => 1, "unit" => "weeks", "weekdays" => [ 1, 3, 7 ]))
        .to eq("Chaque semaine, le lundi, mercredi et dimanche")
      expect(label("anchor_on" => "2026-12-15", "interval" => 1, "unit" => "months")).to eq("Chaque mois, le 15")
      expect(label("anchor_on" => "2026-11-30", "interval" => 1, "unit" => "months", "day" => 31))
        .to eq("Chaque mois, le 31")
      expect(label("anchor_on" => "2026-12-01", "interval" => 3, "unit" => "months")).to eq("Tous les 3 mois, le 1er")
      expect(label("anchor_on" => "2026-11-01", "interval" => 1, "unit" => "years"))
        .to eq("Chaque année, le 1er novembre")
    end
  end
end
