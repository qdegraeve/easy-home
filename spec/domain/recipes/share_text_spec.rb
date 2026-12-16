require "rails_helper"

RSpec.describe Recipes::ShareText do
  def build(**overrides)
    described_class.new(
      name: "Rougail saucisses",
      servings: 4,
      base_servings: 4,
      ingredient_lines: [ "400 g de riz", "2 tomates", "sel, poivre" ].map { |line| Recipes::IngredientLine.parse(line) },
      step_lines: [ "Faire dorer.", "Laisse mijoter 20 min." ],
      good_to_know: nil,
      notes: [],
      source: nil,
      source_url: nil,
      **overrides
    )
  end

  describe "#call" do
    it "writes the name, the ingredients one per line and the numbered steps" do
      expect(build.call).to eq(
        <<~TEXT.chomp
          Rougail saucisses (4 personnes)

          Ingrédients
          - 400 g de riz
          - 2 tomates
          - sel, poivre

          Préparation
          1. Faire dorer.
          2. Laisse mijoter 20 min.
        TEXT
      )
    end

    it "scales the ingredients for the people asked, and leaves the steps alone" do
      text = build(servings: 6).call

      expect(text).to include("Rougail saucisses (6 personnes)", "- 600 g de riz", "- 3 tomates", "- sel, poivre")
      expect(text).to include("2. Laisse mijoter 20 min.")
    end

    it "adds what is good to know after the steps, as it was written" do
      text = build(good_to_know: "Astuce :\nPlus les bananes sont noires, meilleur il est.\n\nSe garde 3 jours.\n").call

      expect(text).to include(
        "2. Laisse mijoter 20 min.\n\nÀ savoir\nAstuce :\nPlus les bananes sont noires, meilleur il est.\n\n" \
        "Se garde 3 jours."
      )
    end

    it "adds the notes with their author, on one line each, and the source with its link" do
      text = build(
        notes: [ [ "Camille", "Sans piment,\nça marche aussi" ], [ "Un ancien membre", "Bon" ] ],
        source: "La recette de mamie",
        source_url: "https://example.com/rougail"
      ).call

      expect(text).to end_with(
        <<~TEXT.chomp
          Notes
          - Camille : Sans piment, ça marche aussi
          - Un ancien membre : Bon

          Source : La recette de mamie
          https://example.com/rougail
        TEXT
      )
    end

    it "writes only the link when the source has no name, and skips what is empty" do
      text = build(ingredient_lines: [], step_lines: [], source_url: "https://example.com/r").call

      expect(text).to eq("Rougail saucisses (4 personnes)\n\nhttps://example.com/r")
    end

    it "keeps special characters as typed, without escaping" do
      text = build(name: "Tarte <aux> pommes & \"cannelle\"", step_lines: [ "Mélanger à 80 % <vite>." ]).call

      expect(text).to include("Tarte <aux> pommes & \"cannelle\" (4 personnes)", "1. Mélanger à 80 % <vite>.")
    end
  end
end
