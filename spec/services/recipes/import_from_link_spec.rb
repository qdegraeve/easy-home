require "rails_helper"

RSpec.describe Recipes::ImportFromLink do
  let(:link) { "https://recettes.example.com/rougail" }
  let(:fetcher) { RecipeImport.fetcher }

  def fixture(name)
    Rails.root.join("spec/fixtures/recipe_import/#{name}.html").read
  end

  it "gives the draft of the recipe the page describes, from the address finally read" do
    fetcher.serve(link, fixture("sections"))

    result = described_class.new.call(url: link)

    expect(result).to be_success
    expect(result.value!.attributes)
      .to include(name: "Tarte aux pommes", source: "recettes.example.com", source_url: link)
  end

  it "fails with :no_recipe when the page does not describe its recipe" do
    fetcher.serve(link, fixture("no_recipe"))
    expect(described_class.new.call(url: link).failure).to eq([ :no_recipe ])

    fetcher.serve(link, "<html><body>Rien</body></html>")
    expect(described_class.new.call(url: link).failure).to eq([ :no_recipe ])
  end

  it "fails with the code of the fetcher" do
    [ :invalid_url, :refused_address, :unreachable, :too_large, :not_html ].each do |code|
      fetcher.fail_with(link, code)

      expect(described_class.new.call(url: link).failure).to eq([ code ])
    end
  end

  it "fails with :invalid_url without an address, and does not read anything" do
    expect(described_class.new.call(url: " ").failure).to eq([ :invalid_url ])
    expect(fetcher.requested).to be_empty
  end
end
