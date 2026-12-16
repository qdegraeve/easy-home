require "rails_helper"

RSpec.describe RecipeImport::TextTranscription do
  subject(:transcription) { described_class.call(text) }

  let(:attributes) { transcription.attributes }

  context "with titles, a table and notes" do
    let(:text) do
      <<~TEXT
        Gâteau de banane pour 8

        Compte environ 1 h 15 en tout, dont la moitié au four.

        Ingrédients (moule à cake de 25 cm)

        | Ingrédient | Quantité |
        |---|---|
        | Bananes mûres | 4 |
        | Farine | 200 g |
        | 150 g | sucre roux |
        | Beurre | 100 g |
        | Œufs | 2 |
        | Sel | 1 pincée |
        1 sachet de levure et 1 c. à café de cannelle

        Astuce

        Plus les bananes sont noires, meilleur il est.

        Étapes

        1. Allume le four à 180 °C. Beurre le moule.
        2) Écrase les bananes à la fourchette.
        Étape 3 : Mélange tout, verse dans le moule et enfourne 45 min.

        Conservation : 3 jours sous cloche.
      TEXT
    end

    it "takes the first title line as the name, without its number of people" do
      expect(attributes[:name]).to eq("Gâteau de banane")
      expect(attributes[:servings]).to eq(8)
    end

    it "puts the table rows in the ingredients, the quantity first, without the header and the separator" do
      expect(attributes[:ingredients].lines.map(&:strip)).to eq(
        [
          "4 bananes mûres",
          "200 g farine",
          "150 g sucre roux",
          "100 g beurre",
          "2 œufs",
          "1 pincée sel",
          "1 sachet de levure et 1 c. à café de cannelle"
        ]
      )
    end

    it "keeps the steps one per line, without their numbers" do
      expect(attributes[:steps]).to eq(
        [
          "Allume le four à 180 °C. Beurre le moule.",
          "Écrase les bananes à la fourchette.",
          "Mélange tout, verse dans le moule et enfourne 45 min."
        ].join("\n")
      )
    end

    it "gathers the introduction, the parenthesis of the title, the titled part and the labelled line in À savoir" do
      expect(attributes[:good_to_know]).to eq(
        [
          "Compte environ 1 h 15 en tout, dont la moitié au four.",
          "Moule à cake de 25 cm",
          "Astuce :\nPlus les bananes sont noires, meilleur il est.",
          "Conservation : 3 jours sous cloche."
        ].join("\n\n")
      )
      expect(transcription.good_to_know_count).to eq(4)
    end

    it "counts what it found and tells the lines with two ingredients" do
      expect(transcription.ingredient_lines.size).to eq(7)
      expect(transcription.step_lines.size).to eq(3)
      expect(transcription.double_ingredient_lines).to eq([ "1 sachet de levure et 1 c. à café de cannelle" ])
      expect(transcription.clamped).to be_empty
    end
  end

  context "without any title" do
    let(:text) do
      <<~TEXT
        Rougail saucisse pour 6
        6 saucisses fumées
        4 tomates
        2 oignons
        sel, poivre

        Coupe les saucisses en rondelles et fais-les blanchir 10 min dans l'eau bouillante.
        Fais-les revenir dans une cocotte sans matière grasse.
        Ajoute les tomates en dés, couvre et laisse mijoter 30 min.
      TEXT
    end

    it "guesses the ingredients from the short lines and the steps from the sentences" do
      expect(attributes).to include(
        name: "Rougail saucisse",
        servings: 6,
        ingredients: "6 saucisses fumées\n4 tomates\n2 oignons\nsel, poivre",
        good_to_know: ""
      )
      expect(attributes[:steps].lines.size).to eq(3)
      expect(transcription.good_to_know_count).to eq(0)
    end
  end

  context "with ingredients and steps in the same block, without a name" do
    let(:text) do
      <<~TEXT
        400 g de riz
        2 oignons
        Fais cuire le riz dans une grande casserole d'eau salée pendant dix minutes, puis égoutte-le soigneusement.
        Fais revenir les oignons.
      TEXT
    end

    it "moves to the steps at the first long sentence" do
      expect(attributes[:name]).to eq("")
      expect(transcription.name_missing?).to be(true)
      expect(attributes[:ingredients]).to eq("400 g de riz\n2 oignons")
      expect(attributes[:steps].lines.size).to eq(2)
    end
  end

  context "with a bulleted list and a Markdown preparation title" do
    let(:text) do
      <<~TEXT
        # Crêpes

        - 250 g de farine
        - 3 œufs
        * **1/2 litre** de lait

        ## Préparation

        - Mélange la farine et les œufs.
        - Ajoute le lait petit à petit.
      TEXT
    end

    it "removes the Markdown and the bullets" do
      expect(attributes).to include(
        name: "Crêpes",
        ingredients: "250 g de farine\n3 œufs\n1/2 litre de lait",
        steps: "Mélange la farine et les œufs.\nAjoute le lait petit à petit."
      )
    end
  end

  context "with an English text" do
    let(:text) do
      <<~TEXT
        Banana bread

        Ingredients
        3 ripe bananas
        200 g flour
        1 pinch of salt

        Instructions
        Mash the bananas in a bowl.
        Mix with the flour and bake for 50 minutes.

        Serves 6
      TEXT
    end

    it "reads the English titles" do
      expect(attributes).to include(
        name: "Banana bread",
        ingredients: "3 ripe bananas\n200 g flour\n1 pinch of salt",
        steps: "Mash the bananas in a bowl.\nMix with the flour and bake for 50 minutes.",
        servings: 6
      )
    end
  end

  context "with the number of people written in the text" do
    it "reads it with its unit" do
      result = described_class.call("Tarte\n\nIngrédients (pour 6 personnes)\n3 pommes")

      expect(result.attributes).to include(servings: 6, good_to_know: "")
    end

    it "does not take a quantity for a number of people" do
      expect(described_class.call("2 oignons\npour 2 oignons de plus").attributes).not_to have_key(:servings)
    end

    it "brings a number out of the limits back and says so" do
      result = described_class.call("Soupe pour 80")

      expect(result.attributes[:servings]).to eq(50)
      expect(result.clamped).to eq([ :servings ])
    end
  end

  context "with a subtitle among the ingredients" do
    let(:text) { "Tarte\n\nIngrédients\n\nPour la pâte\n\n200 g de farine\n\nPour la garniture\n\n3 pommes" }

    it "keeps the ingredients together" do
      expect(attributes[:ingredients]).to eq("200 g de farine\n3 pommes")
      expect(attributes[:good_to_know]).to eq("")
    end
  end

  context "with a short labelled line" do
    it "keeps it as it is in À savoir" do
      result = described_class.call("Tarte\n3 pommes\n\nMélange tout.\n\nConservation : 3 jours")

      expect(result.attributes[:good_to_know]).to eq("Conservation : 3 jours")
    end
  end

  context "with two ingredients in a line" do
    it "tells each of them, but not 'et un peu pour le moule'" do
      result = described_class.call(
        [
          "Ingrédients",
          "100 g de beurre, et un peu pour le moule",
          "1 pincée de sel, et si tu veux une pincée de muscade",
          "2 oignons et 3 gousses d'ail"
        ].join("\n")
      )

      expect(result.double_ingredient_lines).to eq(
        [ "1 pincée de sel, et si tu veux une pincée de muscade", "2 oignons et 3 gousses d'ail" ]
      )
    end
  end

  context "with no text, or a blank one" do
    it "gives an empty recipe" do
      [ "", "  \n\n  ", nil ].each do |blank|
        result = described_class.call(blank)

        expect(result.attributes).to include(name: "", ingredients: "", steps: "", good_to_know: "")
        expect(result.good_to_know_count).to eq(0)
      end
    end
  end

  context "with a single line" do
    it "takes a short line for the name" do
      expect(described_class.call("Gratin de chouchou").attributes).to include(name: "Gratin de chouchou", steps: "")
    end

    it "takes a sentence for something to know" do
      result = described_class.call("Pense à acheter du lait en rentrant.")

      expect(result.attributes).to include(
        name: "",
        ingredients: "",
        good_to_know: "Pense à acheter du lait en rentrant."
      )
    end

    it "takes a quantity for an ingredient" do
      expect(described_class.call("3 oignons").attributes).to include(name: "", ingredients: "3 oignons")
    end
  end

  context "with short lines separated by blank lines" do
    it "keeps steps of one line each, without a title" do
      text = "Tarte\n\n200 g farine\n3 œufs\n\nPréchauffe le four\n\nMélange la farine\n\nEnfourne"

      result = described_class.call(text)

      expect(result.attributes).to include(
        ingredients: "200 g farine\n3 œufs",
        steps: "Préchauffe le four\nMélange la farine\nEnfourne",
        good_to_know: ""
      )
    end

    it "keeps them under a steps title too" do
      result = described_class.call("Tarte\n\nÉtapes\n\nPréchauffe le four\n\nMélange\n\nEnfourne\n\nSers")

      expect(result.attributes[:steps]).to eq("Préchauffe le four\nMélange\nEnfourne\nSers")
    end

    it "keeps a title that nothing follows in À savoir instead of losing it" do
      result = described_class.call("Tarte\n\n200 g farine\n\nMélange tout.\n\nAstuces")

      expect(result.attributes).to include(steps: "Mélange tout.", good_to_know: "Astuces")
    end
  end

  context "with titles but no blank line, as in a chat" do
    it "still starts the parts at their titles" do
      result = described_class.call("Salade\nIngrédients :\n200 g farine\nPréparation :\nMélange")

      expect(result.attributes).to include(name: "Salade", ingredients: "200 g farine", steps: "Mélange")
    end
  end

  context "with subtitles of the ingredients before any steps" do
    it "keeps every part in the ingredients" do
      text = "Tarte\n\nPour la pâte\n\n200 g farine\n1 œuf\n\nPour la garniture\n\n3 pommes\n\n" \
        "Étale la pâte.\nAjoute les pommes."

      expect(described_class.call(text).attributes).to include(
        ingredients: "200 g farine\n1 œuf\n3 pommes",
        steps: "Étale la pâte.\nAjoute les pommes."
      )
    end
  end

  context "with what is pasted from a chat, a site or an assistant" do
    it "reads a notes title glued to its lines after the steps" do
      text = "Crêpes\nIngrédients\n250 g farine\nPréparation\nMélange.\nCuis.\nAstuce\nAjoute du rhum."

      expect(described_class.call(text).attributes).to include(
        ingredients: "250 g farine",
        steps: "Mélange.\nCuis.",
        good_to_know: "Astuce :\nAjoute du rhum."
      )
    end

    it "drops the lines that only say « Étape 1 »" do
      text = "Crêpes\n\nIngrédients\n\n250 g farine\n\nPréparation\n\nÉtape 1\n\nMélange la farine.\n\nÉtape 2\n\nCuis."

      expect(described_class.call(text).attributes[:steps]).to eq("Mélange la farine.\nCuis.")
    end

    it "keeps an introduction that starts like a quantity out of the ingredients" do
      result = described_class.call("Crêpes\n\nUn classique facile.\n\n250 g farine\n3 œufs\n\nMélange tout.")

      expect(result.attributes).to include(ingredients: "250 g farine\n3 œufs", good_to_know: "Un classique facile.")
    end

    it "keeps the number of people and the subtitles out of the ingredients" do
      text = "Crêpes\n\nIngrédients\nPour 6 personnes\nPour la pâte :\n250 g farine\n\nÉtapes\nMélange."

      expect(described_class.call(text).attributes).to include(ingredients: "250 g farine", servings: 6)
    end

    it "reads titles and labels with a non-breaking space before the colon" do
      result = described_class.call("Crêpes\n\nPréparation\u00a0:\nMélange.\n\nAstuce\u00a0: du rhum.")

      expect(result.attributes).to include(steps: "Mélange.", good_to_know: "Astuce : du rhum.")
    end

    it "ignores the emoji in front of titles and lines" do
      text = "Crêpes\n\n🥣 Ingrédients\n✅ 250 g farine\n✅ 3 œufs\n\n👩‍🍳 Préparation\n1. Mélange."

      expect(described_class.call(text).attributes).to include(ingredients: "250 g farine\n3 œufs", steps: "Mélange.")
    end

    it "splits the ingredients written on the line of their title" do
      result = described_class.call("Crêpes\n\nIngrédients : farine, œufs, lait\n\nMélange tout.")

      expect(result.attributes).to include(ingredients: "farine\nœufs\nlait", steps: "Mélange tout.")
    end
  end

  it "does not turn a table row of two words around" do
    expect(described_class.call("| Poivre | sel |").attributes[:ingredients]).to eq("Poivre sel")
  end

  context "with text too long for the model" do
    it "keeps whole lines within the limits and says which ones were cut" do
      long = "#{'a' * 150} #{'b' * 100}."
      ingredients = (1..600).map { |number| "#{number} oignons" }.join("\n")
      text = "Ingrédients\n#{ingredients}\n\nÉtapes\n#{([ long ] * 100).join("\n")}"

      result = described_class.call(text)

      expect(result.attributes[:ingredients].length).to be <= Recipe::INGREDIENTS_MAX
      expect(result.attributes[:ingredients].lines.last).to match(/\A\d+ oignons\n?\z/)
      expect(result.attributes[:steps].length).to be <= Recipe::STEPS_MAX
      expect(result.clamped).to contain_exactly(:ingredients, :steps)
    end
  end

  it "drops invisible characters and carriage returns" do
    result = described_class.call("Tarte\r\n​3 pommes\r\n")

    expect(result.attributes).to include(name: "Tarte", ingredients: "3 pommes")
  end
end
