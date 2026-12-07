require "rails_helper"

# The autocomplete of the list (docs/conception/liste-de-courses.md, § 7): the catalogue of the household comes with
# the page, in one query, searched in the phone.
RSpec.describe "Shopping catalogue in the list", type: :request do
  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }

  before { post session_path, params: { email: user.email, password: "passwordpassword" } }

  def catalogue
    JSON.parse(response.parsed_body.at_css("script[data-shopping-autocomplete-target=catalogue]").text)
  end

  it "sends the articles of the household, with their store, aisle and purchases, and those in the list" do
    leclerc = create(:store, household:, name: "Leclerc")
    household.shopping_products.create!(key: "lait", name: "Lait", store: leclerc, aisle: "Frais", purchases_count: 4,
                                        last_added_at: 1.day.ago)
    household.shopping_products.create!(key: "piles", name: "Piles", purchases_count: 0, last_added_at: 2.days.ago)
    create(:household).shopping_products.create!(key: "biere", name: "Bière", last_added_at: 1.hour.ago)
    create(:shopping_item, household:, name: "Lait")

    get shopping_items_path

    expect(catalogue["products"]).to eq([
      { "name" => "Lait", "key" => "lait", "store" => "Leclerc", "aisle" => "Frais", "purchases" => 4 },
      { "name" => "Piles", "key" => "piles", "store" => nil, "aisle" => nil, "purchases" => 0 }
    ])
    expect(catalogue["inList"]).to eq([ "lait" ])
  end

  it "sends the units of Shopping::Entry, the only list, for a quantity typed before the name" do
    get shopping_items_path

    field = response.parsed_body.at_css("[data-shopping-autocomplete-units-value]")
    expect(JSON.parse(field["data-shopping-autocomplete-units-value"])).to eq(Shopping::Entry::UNITS)
  end

  it "keeps a name with a closing script tag inside the JSON" do
    household.shopping_products.create!(key: "x", name: "</script><b>x</b>", last_added_at: Time.current)

    get shopping_items_path

    expect(catalogue["products"].first["name"]).to eq("</script><b>x</b>")
  end
end
