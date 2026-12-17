require "rails_helper"

RSpec.describe RecipeImport::JsonLd do
  def page(*scripts)
    scripts.map { |json| %(<script type="application/ld+json">#{json}</script>) }.join.then do |content|
      "<!DOCTYPE html><html><head>#{content}</head><body></body></html>"
    end
  end

  def fixture(name)
    Rails.root.join("spec/fixtures/recipe_import/#{name}.html").read
  end

  it "finds the Recipe inside a @graph, its @type being an array" do
    recipe = described_class.recipe_from(fixture("graph"))

    expect(recipe["name"]).to eq("Rougail saucisses")
    expect(recipe["recipeIngredient"].size).to eq(4)
  end

  it "finds the Recipe among the elements of an array, its @type a schema.org address" do
    expect(described_class.recipe_from(fixture("sections"))["name"]).to eq("Tarte aux pommes")
  end

  it "finds a Recipe at the root, its type a string, or prefixed" do
    expect(described_class.recipe_from(page('{ "@type": "Recipe", "name": "A" }'))["name"]).to eq("A")
    expect(described_class.recipe_from(page('{ "@type": "schema:Recipe", "name": "B" }'))["name"]).to eq("B")
    expect(described_class.recipe_from(page('{ "@type": ["Thing", "Recipe"], "name": "C" }'))["name"]).to eq("C")
  end

  it "prefers a Recipe that has ingredients or steps, in whichever script it is" do
    html = page(
      '{ "@type": "Recipe", "name": "Vide" }',
      '{ "@type": "Recipe", "name": "Pleine", "recipeIngredient": ["1 oeuf"] }'
    )

    expect(described_class.recipe_from(html)["name"]).to eq("Pleine")
  end

  it "returns the Recipe even when it is empty, so that the caller decides" do
    expect(described_class.recipe_from(page('{ "@type": "Recipe", "name": "Vide" }'))["name"]).to eq("Vide")
  end

  it "is nil without a Recipe, with invalid JSON, or without JSON-LD" do
    expect(described_class.recipe_from(fixture("no_recipe"))["name"]).to eq("Sans ingrédients ni étapes")
    expect(described_class.recipe_from(page('{ "@type": "Article" }'))).to be_nil
    expect(described_class.recipe_from(page("{ not json"))).to be_nil
    expect(described_class.recipe_from(page('"Recipe"', "42", "null", "[]"))).to be_nil
    expect(described_class.recipe_from("<html><body><p>Rien</p></body></html>")).to be_nil
    expect(described_class.recipe_from("")).to be_nil
    expect(described_class.recipe_from(nil)).to be_nil
  end

  it "reads the JSON that real sites write: raw line breaks in a string, a trailing comma" do
    json = %({ "@type": "Recipe", "name": "Rougail\nsaucisses", "recipeIngredient": ["1 oeuf",], })

    expect(described_class.recipe_from(page(json))["name"]).to eq("Rougail\nsaucisses")
  end

  it "reads the JSON wrapped in a comment or in a CDATA section" do
    recipe = '{ "@type": "Recipe", "name": "Enveloppée" }'

    expect(described_class.recipe_from(page("<!-- #{recipe} -->"))["name"]).to eq("Enveloppée")
    expect(described_class.recipe_from(page("\n<!--\n#{recipe}\n-->\n"))["name"]).to eq("Enveloppée")
    expect(described_class.recipe_from(page("<![CDATA[ #{recipe} ]]>"))["name"]).to eq("Enveloppée")
    expect(described_class.recipe_from(page("//<![CDATA[\n#{recipe}\n//]]>"))["name"]).to eq("Enveloppée")
  end

  it "finds the Recipe that is the main entity of a page, in a graph or not" do
    page_json = '{ "@type": "WebPage", "mainEntity": { "@type": "Recipe", "name": "Principale" } }'
    graph_json = '{ "@graph": [ { "@type": "WebPage", "mainEntity": [ { "@type": "Recipe", "name": "Du graphe" } ] } ] }'

    expect(described_class.recipe_from(page(page_json))["name"]).to eq("Principale")
    expect(described_class.recipe_from(page(graph_json))["name"]).to eq("Du graphe")
  end

  it "ignores a script that is not JSON-LD" do
    html = '<script type="text/javascript">{ "@type": "Recipe", "name": "Non" }</script>'

    expect(described_class.recipe_from(html)).to be_nil
  end

  it "does not read a script that is too big" do
    big = %({ "@type": "Recipe", "name": "#{'a' * described_class::MAX_SCRIPT_SIZE}" })

    expect(described_class.recipe_from(page(big))).to be_nil
  end

  it "does not read a JSON nested too deep" do
    deep = ("[" * 50) + '{ "@type": "Recipe" }' + ("]" * 50)

    expect(described_class.recipe_from(page(deep))).to be_nil
  end

  it "does not look for a Recipe deeper than a few graphs" do
    nested = '{ "@type": "Recipe", "name": "Trop profonde" }'
    5.times { nested = %({ "@graph": [#{nested}] }) }

    expect(described_class.recipe_from(page(nested))).to be_nil
  end

  it "reads a bounded number of nodes" do
    filler = ([ "{}" ] * (described_class::MAX_NODES + 10)).join(",")
    json = %([#{filler}, { "@type": "Recipe", "name": "Après la limite" }])

    expect(described_class.recipe_from(page(json))).to be_nil
  end

  it "reads a bounded number of scripts" do
    scripts = Array.new(described_class::MAX_SCRIPTS) { '{ "@type": "Article" }' } +
              [ '{ "@type": "Recipe", "name": "Trop loin" }' ]

    expect(described_class.recipe_from(page(*scripts))).to be_nil
  end

  it "survives a page whose tree is too deep to parse" do
    html = "<div>" * 2_000 + '<script type="application/ld+json">{ "@type": "Recipe" }</script>'

    expect { described_class.recipe_from(html) }.not_to raise_error
  end

  it "does not instantiate anything from a JSON that asks for it" do
    html = page('{ "json_class": "Object", "@type": "Recipe", "name": "Simple" }')

    expect(described_class.recipe_from(html)).to eq(
      { "json_class" => "Object", "@type" => "Recipe", "name" => "Simple" }
    )
  end
end
