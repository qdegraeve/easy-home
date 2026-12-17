require "rails_helper"

RSpec.describe RecipeImport::DraftBuilder do
  let(:url) { "https://www.recettes.example.com/rougail?utm=1" }

  def build(recipe, page_url = url)
    described_class.call(recipe, url: page_url)
  end

  def fixture_recipe(name)
    RecipeImport::JsonLd.recipe_from(Rails.root.join("spec/fixtures/recipe_import/#{name}.html").read)
  end

  it "maps a recipe of a @graph" do
    draft = build(fixture_recipe("graph"))

    expect(draft.attributes).to eq(
      name: "Rougail saucisses",
      course: "main",
      prep_minutes: 15,
      cook_minutes: 65,
      servings: 6,
      ingredients: "6 saucisses fumées\n2 tomates\n1 oignon\nsel, poivre",
      steps: "Fais dorer les saucisses.\nAjoute les tomates et laisse mijoter 20 min.",
      source: "recettes.example.com",
      source_url: url
    )
    expect(draft.clamped).to be_empty
  end

  it "reads sections of steps, steps named instead of texted, and a text of ingredients" do
    draft = build(fixture_recipe("sections"))

    expect(draft.attributes).to include(
      course: "dessert",
      prep_minutes: 0,
      cook_minutes: 60,
      servings: 8,
      ingredients: "250 g de farine\n125 g de beurre\n4 pommes",
      steps: "Mélange la farine et le beurre.\nLaisse reposer 30 min.\nÉtale les pommes. Enfourne 35 min."
    )
  end

  it "keeps only plain text, whatever the fields hold" do
    attributes = build(fixture_recipe("malicious")).attributes

    expect(attributes).to include(
      name: "Gâteau & crème",
      servings: 12,
      ingredients: "2 œufs frais\nsel\n100 g de sucre gnirts",
      steps: "Mélange.\nCuis 10 min.\nSers.\nÉtape numérotée"
    )
    attributes.values.grep(String).each { |value| expect(value).not_to match(/<|onerror|javascript/) }
  end

  it "is nil when the recipe has neither ingredients nor steps" do
    expect(build("@type" => "Recipe", "name" => "Vide")).to be_nil
    expect(build("@type" => "Recipe", "recipeIngredient" => [ " ", "<br>" ], "recipeInstructions" => [])).to be_nil
    expect(build(nil)).to be_nil
    expect(build("a recipe")).to be_nil
  end

  it "builds a recipe the model accepts" do
    attributes = build(fixture_recipe("graph")).attributes

    expect(Recipe.new(attributes.merge(household: build_stubbed(:household)))).to be_valid
  end

  describe "steps" do
    it "reads a text, one step a line, the numbering of the site removed" do
      steps = build("recipeInstructions" => "1. Coupe.\n2) Cuis.\nÉtape 3 : Sers.\n12 - Mange.\n2 oeufs à ajouter")
        .attributes[:steps]

      expect(steps).to eq("Coupe.\nCuis.\nSers.\nMange.\n2 oeufs à ajouter")
    end

    it "reads texts, steps with a text or a name, and a step that is a text of several lines as one step" do
      recipe = {
        "recipeInstructions" => [
          "Un",
          { "@type" => "HowToStep", "text" => "Deux\nsuite de deux" },
          { "@type" => "HowToStep", "name" => "Trois" },
          { "@type" => "HowToStep" },
          12,
          nil
        ]
      }

      expect(build(recipe).attributes[:steps]).to eq("Un\nDeux suite de deux\nTrois")
    end

    it "reads steps in sections of sections, up to a depth" do
      deep = { "@type" => "HowToStep", "text" => "Trop profond" }
      4.times { deep = { "@type" => "HowToSection", "itemListElement" => [ deep ] } }
      recipe = {
        "recipeInstructions" => [
          { "@type" => "HowToSection", "itemListElement" => [ { "@type" => "HowToSection", "itemListElement" => [
            { "text" => "Profonde" }
          ] } ] },
          deep
        ]
      }

      expect(build(recipe).attributes[:steps]).to eq("Profonde")
    end

    it "reads an ItemList of ListItem, whose item is a step or a text" do
      recipe = {
        "recipeInstructions" => {
          "@type" => "ItemList",
          "itemListElement" => [
            { "@type" => "ListItem", "position" => 1, "item" => { "@type" => "HowToStep", "text" => "A" } },
            { "@type" => "ListItem", "position" => 2, "item" => "B" }
          ]
        }
      }

      expect(build(recipe).attributes[:steps]).to eq("A\nB")
    end

    it "strips the tags of a step escaped twice" do
      recipe = { "recipeInstructions" => "&lt;p&gt;Mix&lt;/p&gt;&lt;p&gt;Bake&lt;/p&gt;" }

      expect(build(recipe).attributes[:steps]).to eq("Mix\nBake")
    end

    it "reads an ItemList of steps" do
      recipe = { "recipeInstructions" => { "@type" => "ItemList", "itemListElement" => [ { "text" => "A" } ] } }

      expect(build(recipe).attributes[:steps]).to eq("A")
    end
  end

  describe "ingredients" do
    it "reads a list, a single text of lines, and the old name of the field" do
      expect(build("recipeIngredient" => [ "1 oeuf", " ", "2 <b>pommes</b>" ]).attributes[:ingredients])
        .to eq("1 oeuf\n2 pommes")
      expect(build("recipeIngredient" => "1 oeuf\n2 pommes").attributes[:ingredients]).to eq("1 oeuf\n2 pommes")
      expect(build("ingredients" => [ "1 oeuf" ]).attributes[:ingredients]).to eq("1 oeuf")
    end

    it "reads a bounded number of lines" do
      recipe = { "recipeIngredient" => Array.new(described_class::MAX_LINES + 50) { |index| "ingrédient #{index}" } }

      expect(build(recipe).attributes[:ingredients].lines.size).to eq(described_class::MAX_LINES)
    end
  end

  describe "times" do
    it "reads the preparation and the cooking" do
      attributes = build("recipeInstructions" => "A", "prepTime" => "PT10M", "cookTime" => "PT1H").attributes

      expect(attributes).to include(prep_minutes: 10, cook_minutes: 60)
    end

    it "takes the total time for the cooking when the site gives neither part" do
      expect(build("recipeInstructions" => "A", "totalTime" => "PT50M").attributes)
        .to include(prep_minutes: 0, cook_minutes: 50)
    end

    it "does not count the total time twice" do
      attributes = build("recipeInstructions" => "A", "prepTime" => "PT10M", "totalTime" => "PT50M").attributes

      expect(attributes).to include(prep_minutes: 10, cook_minutes: 0)
    end

    it "gives zero for a time it cannot read" do
      expect(build("recipeInstructions" => "A", "prepTime" => "bientôt", "cookTime" => "P1Y").attributes)
        .to include(prep_minutes: 0, cook_minutes: 0)
    end

    it "brings a time back to the limit and says so" do
      draft = build("recipeInstructions" => "A", "prepTime" => "P3D", "cookTime" => "PT10M")

      expect(draft.attributes).to include(prep_minutes: Recipe::MINUTES_MAX, cook_minutes: 10)
      expect(draft.clamped).to eq([ :prep_minutes ])
    end
  end

  describe "servings" do
    {
      4 => 4,
      "6" => 6,
      "6 personnes" => 6,
      "6-8 parts" => 6,
      "Makes 12 cookies" => 12,
      [ "8", "8 slices" ] => 8,
      [ 2, "2 servings" ] => 2,
      "plusieurs" => 4,
      "" => 4,
      nil => 4,
      0 => 4,
      "0 part" => 4
    }.each do |value, servings|
      it "reads #{value.inspect} as #{servings}" do
        expect(build("recipeInstructions" => "A", "recipeYield" => value).attributes[:servings]).to eq(servings)
      end
    end

    it "brings a yield over the limit back to it and says so" do
      draft = build("recipeInstructions" => "A", "recipeYield" => "120 biscuits")

      expect(draft.attributes[:servings]).to eq(Recipe::SERVINGS_RANGE.max)
      expect(draft.clamped).to eq([ :servings ])
    end
  end

  describe "course" do
    {
      "Dessert" => "dessert",
      "Desserts et gâteaux" => "dessert",
      "Entrée" => "starter",
      "Appetizer" => "starter",
      "Apéritif" => "apero",
      "Goûter" => "snack",
      "Plat principal" => "main",
      "Plat" => "main",
      "Soupe" => "main",
      "" => "main",
      nil => "main",
      [ "Plat", "Dessert" ] => "dessert",
      [ "Cuisine réunionnaise", "Entrées" ] => "starter",
      12 => "main"
    }.each do |category, course|
      it "reads the category #{category.inspect} as #{course}" do
        expect(build("recipeInstructions" => "A", "recipeCategory" => category).attributes[:course]).to eq(course)
      end
    end
  end

  describe "the limits of the model" do
    it "cuts a name and a source and says so" do
      long = "a" * (Recipe::NAME_MAX + 20)
      draft = build({ "name" => long, "recipeInstructions" => "A" }, "https://#{'b' * 310}.example.com/")

      expect(draft.attributes[:name].length).to eq(Recipe::NAME_MAX)
      expect(draft.attributes[:source].length).to eq(Recipe::SOURCE_MAX)
      expect(draft.clamped).to contain_exactly(:name, :source)
    end

    it "keeps whole lines of ingredients and of steps, as many as the limit takes, and says so" do
      lines = Array.new(400) { |index| "ingrédient #{index} " + ("x" * 30) }
      steps = Array.new(200) { |index| "étape #{index} " + ("y" * 100) }
      draft = build("recipeIngredient" => lines, "recipeInstructions" => steps)

      expect(draft.attributes[:ingredients].length).to be <= Recipe::INGREDIENTS_MAX
      expect(draft.attributes[:ingredients].lines.last.strip).to end_with("x" * 30)
      expect(draft.attributes[:steps].length).to be <= Recipe::STEPS_MAX
      expect(draft.attributes[:steps].lines.last.strip).to end_with("y" * 100)
      expect(draft.clamped).to contain_exactly(:ingredients, :steps)
      expect(Recipe.new(draft.attributes.merge(name: "Gâteau", household: build_stubbed(:household)))).to be_valid
    end

    it "cuts a single line that is longer than the limit" do
      draft = build("recipeIngredient" => [ "z" * (Recipe::INGREDIENTS_MAX + 5) ])

      expect(draft.attributes[:ingredients].length).to eq(Recipe::INGREDIENTS_MAX)
      expect(draft.clamped).to eq([ :ingredients ])
    end

    it "leaves out an address that is too long for the source link, and says so" do
      draft = build({ "recipeInstructions" => "A" }, "https://recettes.example.com/#{'a' * 500}")

      expect(draft.attributes[:source_url]).to eq("")
      expect(draft.clamped).to eq([ :source_url ])
    end
  end
end
