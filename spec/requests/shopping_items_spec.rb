require "rails_helper"

# The shopping list (docs/conception/liste-de-courses.md): one per household, for its managers and members.
RSpec.describe "Shopping items", type: :request do
  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def item(name, **attributes)
    create(:shopping_item, household:, name:, **attributes)
  end

  def rows
    response.parsed_body.css("main ul > li").map { |row| row.text.squish }
  end

  it "redirects a visitor to the sign in form" do
    get shopping_items_path

    expect(response).to redirect_to(new_session_path)
  end

  it "lists what is to buy in the order added, then the basket, without the cleared articles" do
    item("Lait", quantity: "2")
    item("Pain", checked_at: Time.current)
    item("Beurre", added_by: create(:user, name: "Léa"))
    item("Café", cleared_at: Time.current, checked_at: Time.current)
    create(:shopping_item, name: "Ailleurs")
    sign_in

    get shopping_items_path

    expect(rows).to eq([ "Lait", "Beurre ajouté par Léa", "Pain" ])
    quantities = response.parsed_body.css("main li input[name=quantity]")
    expect(quantities.map { |field| [ field["aria-label"], field["value"] ] })
      .to eq([
        [ "Quantité de « Lait »", "2" ],
        [ "Quantité de « Beurre »", nil ],
        [ "Quantité de « Pain »", nil ]
      ])
    checks = response.parsed_body.css("main li button[aria-pressed]")
    expect(checks.map { |button| button["aria-label"] })
      .to eq([ "Cocher « Lait »", "Cocher « Beurre »", "Remettre « Pain » dans la liste" ])
    expect(response.parsed_body.at_css("#basket h2").text.squish).to eq("Dans le panier 1")
    expect(response.parsed_body.css("form button").map { |button| button.text.squish }).to include("Vider le panier")
  end

  it "adds what is typed, once, and says why a name is refused" do
    sign_in

    post shopping_items_path, params: { shopping_item: { name: "3 avocats" } }
    expect(response).to redirect_to(shopping_items_path)
    post shopping_items_path, params: { shopping_item: { name: "Avocats" } }
    expect(household.shopping_items.pluck(:name, :quantity)).to eq([ [ "Avocats", "3" ] ])

    post shopping_items_path, params: { shopping_item: { name: "x" * 120 } }
    expect(flash[:alert]).to eq("Article est trop long (pas plus de 100 caractères)")
  end

  it "answers a sending in the background with nothing, its message kept for the refresh of the list" do
    sign_in

    post shopping_items_path, params: { shopping_item: { name: "" } }, headers: { "X-Background-Submit" => "1" }
    expect(response).to have_http_status(:no_content)

    get shopping_items_path
    expect(response.parsed_body.at_css("#toasts").text.squish).to include("Article doit être rempli(e)")
  end

  it "checks an article, unchecks it, changes it and takes it out of the list" do
    milk = item("Lait")
    sign_in

    post shopping_item_check_path(milk)
    expect(milk.reload).to have_attributes(checked_at: be_present, checked_by: user)
    delete shopping_item_check_path(milk)
    expect(milk.reload.checked_at).to be_nil

    get edit_shopping_item_path(milk)
    expect(response.parsed_body.at_css("h1").text.squish).to eq("Modifier « Lait »")
    patch shopping_item_path(milk), params: { shopping_item: { name: "Lait", quantity: "6" } }
    expect(flash[:notice]).to eq("« Lait » enregistré.")
    expect(milk.reload.quantity).to eq("6")

    item("Beurre")
    patch shopping_item_path(milk), params: { shopping_item: { name: "beurre" } }
    expect(response).to have_http_status(:unprocessable_content)
    expect(response.parsed_body.text).to include("Cet article est déjà dans la liste")

    delete shopping_item_path(milk)
    expect(flash[:notice]).to eq("« Lait » retiré de la liste.")
    expect(ShoppingItem.exists?(milk.id)).to be(false)
  end

  it "takes an article out of the list from its cross, with Annuler in the toast to add it back where it was" do
    leclerc = create(:store, household:, name: "Leclerc")
    milk = item("Lait", quantity: "2 L", store: leclerc, aisle: "Frais")
    sign_in
    get shopping_items_path
    expect(response.parsed_body.at_css("button[aria-label='Retirer « Lait » de la liste']")).to be_present

    delete shopping_item_path(milk), headers: { "X-Background-Submit" => "1" }
    expect(response).to have_http_status(:no_content)
    expect(ShoppingItem.exists?(milk.id)).to be(false)

    get shopping_items_path
    undo = response.parsed_body.at_css("#toasts form")
    expect(response.parsed_body.at_css("#toasts").text.squish).to include("« Lait » retiré de la liste.")
    fields = undo.css("input[name^=shopping_item]").to_h { |field| [ field["name"][/\[(.+)\]/, 1], field["value"] ] }
    expect(fields).to eq("name" => "Lait", "quantity" => "2 L", "store_id" => leclerc.id.to_s)

    post undo["action"], params: { shopping_item: fields }
    expect(household.shopping_items.sole)
      .to have_attributes(name: "Lait", quantity: "2 L", store: leclerc, aisle: "Frais")
  end

  it "clears the basket, with Annuler in the toast to bring it back" do
    bread = item("Pain", checked_at: Time.current)
    item("Lait")
    sign_in

    post shopping_clearance_path
    expect(flash[:notice]).to eq("1 article retiré de la liste.")
    follow_redirect!
    expect(rows.join).not_to include("Pain")
    undo = response.parsed_body.at_css("#toasts form")
    expect(undo["action"]).to eq(shopping_clearance_path)
    expect(undo.at_css("input[name='item_ids[]']")["value"]).to eq(bread.id.to_s)

    delete shopping_clearance_path, params: { item_ids: [ bread.id ] }
    expect(flash[:notice]).to eq("1 article remis dans le panier.")
    expect(bread.reload.cleared_at).to be_nil
  end

  it "is closed to a guest, even given everything: a page in the Android tab, no tab in the browser" do
    guest = create(:household_member, household:, role: :guest, guest_full_access: true).user
    milk = item("Lait")
    sign_in(guest)

    get shopping_items_path
    expect(response).to have_http_status(:forbidden)
    expect(response.parsed_body.at_css("main").text.squish).to include("Réservée au foyer")
    expect(response.parsed_body.at_css("main").text).not_to include("Lait")
    expect(response.parsed_body.css("nav[aria-label=Sections] a").map { |tab| tab.text.squish })
      .to eq(%w[Tâches Agenda Maison])
    post shopping_items_path, params: { shopping_item: { name: "Bière" } }
    expect(response).to have_http_status(:forbidden)
    post shopping_item_check_path(milk)
    expect(response).to have_http_status(:not_found)
    post shopping_clearance_path
    expect(response).to have_http_status(:forbidden)
    expect(household.shopping_items.pluck(:name)).to eq([ "Lait" ])
  end

  it "never touches the list of another household" do
    milk = item("Lait", checked_at: Time.current)
    bread = item("Pain", checked_at: 1.hour.ago, cleared_at: Time.current)
    sign_in(create(:user, :with_household))

    get edit_shopping_item_path(milk)
    expect(response).to have_http_status(:not_found)
    patch shopping_item_path(milk), params: { shopping_item: { name: "Bière" } }
    expect(response).to have_http_status(:not_found)
    delete shopping_item_path(milk)
    expect(response).to have_http_status(:not_found)
    delete shopping_item_check_path(milk)
    expect(response).to have_http_status(:not_found)
    delete shopping_clearance_path, params: { item_ids: [ bread.id ] }
    delete shopping_clearance_path, params: { item_ids: { "0" => bread.id } }
    expect(response).to redirect_to(shopping_items_path)

    expect(milk.reload).to have_attributes(name: "Lait", checked_at: be_present)
    expect(bread.reload.cleared_at).to be_present
  end
end
