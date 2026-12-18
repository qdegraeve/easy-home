require "rails_helper"

# The addresses of the community (ADR 0033, docs/conception/plusieurs-foyers.md, § 5): the addresses of every household
# of the account in one list, the household of a new address, the section whatever the active household. A guest sees
# no address.
RSpec.describe "Addresses of the community", type: :request do
  let(:user) { create(:user, name: "Camille") }
  let!(:case_household) { create(:household_member, user:, household: create(:household, name: "La Case")).household }
  let!(:gite) { create(:household_member, user:, household: create(:household, name: "Le Gîte")).household }
  let!(:paul) do
    create(:household_member, user:, household: create(:household, name: "Maison de Paul"), role: :guest).household
  end
  let(:stranger) { create(:household, name: "Étranger") }

  before { post session_path, params: { email: user.email, password: "passwordpassword" } }

  def select_household(household)
    post household_selection_path(household)
  end

  def row_for(contact)
    response.parsed_body.at_css("##{ActionView::RecordIdentifier.dom_id(contact)}")
  end

  def active_household_name
    get today_path
    response.parsed_body.at_css("button[aria-haspopup=dialog]")["aria-label"]
  end

  describe "the list" do
    let!(:payet) { create(:contact, household: case_household, name: "Dr Payet", category: "health") }
    let!(:plombier) { create(:contact, household: gite, name: "Alain Plombier", category: "repairs") }

    before do
      create(:contact, household: paul, name: "Cabinet de Paul", category: "health")
      create(:contact, household: stranger, name: "Cabinet Étranger", category: "health")
    end

    it "lists the addresses of every household where the account is a member, each with its household" do
      get contacts_path

      expect(response).to have_http_status(:ok)
      expect(response.body).not_to include("Cabinet de Paul", "Cabinet Étranger")
      expect(row_for(payet).text.squish).to include("Dr Payet", "La Case")
      expect(row_for(plombier).text.squish).to include("Alain Plombier", "Le Gîte")
      expect(row_for(payet)["data-household"]).to eq(case_household.id.to_s)
      expect(row_for(plombier)["data-household"]).to eq(gite.id.to_s)
    end

    it "keeps the groups by category across households" do
      get contacts_path

      expect(response.parsed_body.css("main section h2").map { |heading| heading.text.squish })
        .to eq([ "Santé", "Dépannage" ])
    end

    it "makes the tag of the active household light and the others dark" do
      get contacts_path

      expect(row_for(payet).at_css("span.bg-sheet").text).to eq("La Case")
      expect(row_for(payet).at_css("span.bg-ink")).to be_nil
      expect(row_for(plombier).at_css("span.bg-ink").text).to eq("Le Gîte")

      select_household(gite)
      get contacts_path

      expect(row_for(payet).at_css("span.bg-ink").text).to eq("La Case")
      expect(row_for(plombier).at_css("span.bg-sheet").text).to eq("Le Gîte")
    end

    it "offers the household filter, the households by name after 'Tous les foyers', without the guest one" do
      get contacts_path

      select = response.parsed_body.at_css("select[data-contact-search-target=household]")
      expect(select.css("option").map { |option| [ option.text, option["value"] ] }).to eq(
        [ [ "Tous les foyers", "" ], [ "La Case", case_household.id.to_s ], [ "Le Gîte", gite.id.to_s ] ]
      )
    end

    it "gathers the favorites of every household in Favoris, each keeping its household" do
      payet.update!(favorite: true)
      plombier.update!(favorite: true)

      get contacts_path

      favorites = response.parsed_body.at_css("section[aria-labelledby=contacts-favorites]")
      expect(favorites.text.squish).to include("Dr Payet", "Alain Plombier", "La Case", "Le Gîte")
      expect(response.parsed_body.css("main section h2").map { |heading| heading.text.squish }).to eq([ "Favoris" ])
    end

    it "shows the section whatever the active household, even a household where the account is a guest" do
      select_household(paul)

      get contacts_path

      expect(response).to have_http_status(:ok)
      expect(response.body).to include("Dr Payet", "Alain Plombier")
      expect(response.body).not_to include("Cabinet de Paul")
      get root_path
      expect(response.parsed_body.css("a").map { |link| link["href"] }).to include(contacts_path)
    end

    it "counts the addresses of the community on the wall poster, even from a guest household" do
      select_household(paul)

      get root_path

      expect(response.parsed_body.at_css("[data-section=addresses]").text).to include("2 adresses")
    end
  end

  describe "the list of an account with a single address book" do
    let(:solo) { create(:user, :with_household) }

    before do
      create(:contact, household: solo.households.sole, name: "Dr Payet")
      delete session_path
      post session_path, params: { email: solo.email, password: "passwordpassword" }
    end

    it "has neither tag nor household filter" do
      get contacts_path

      expect(response.body).to include("Dr Payet")
      expect(response.parsed_body.at_css("select")).to be_nil
      expect(response.parsed_body.at_css("span.bg-sheet, span.bg-ink")).to be_nil
    end

    it "is still an address book when the other household is one where the account is a guest" do
      create(:household_member, user: solo, household: paul, role: :guest)

      get contacts_path

      expect(response.parsed_body.at_css("select")).to be_nil
      expect(response.parsed_body.at_css("span.bg-sheet, span.bg-ink")).to be_nil
    end
  end

  describe "an account which is a guest everywhere" do
    it "sees no address" do
      guest = create(:household_member, household: stranger, role: :guest, guest_full_access: true).user
      delete session_path
      post session_path, params: { email: guest.email, password: "passwordpassword" }

      get contacts_path

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "the sheet of an address of another household" do
    let!(:plombier) { create(:contact, household: gite, name: "Alain Plombier", favorite: false) }

    it "says its household under the title" do
      get contact_path(plombier)

      expect(response.parsed_body.text.squish).to include("Alain Plombier", "Le Gîte")
    end

    it "does not make its household the active one" do
      expect(active_household_name).to include("La Case")

      get contact_path(plombier)
      expect(response).to have_http_status(:ok)

      expect(active_household_name).to include("La Case")
    end

    it "keeps the rights of that household: favorite, update and destroy still work" do
      post contact_favorite_path(plombier)
      expect(plombier.reload.favorite).to be(true)

      patch contact_path(plombier), params: { contact: { name: "Alain Pro" } }
      expect(response).to redirect_to(contacts_path)
      expect(plombier.reload.name).to eq("Alain Pro")

      delete contact_path(plombier)
      expect(response).to redirect_to(contacts_path)
      expect(Contact.exists?(plombier.id)).to be(false)
    end

    it "ignores a household sent with the address on update" do
      patch contact_path(plombier), params: { contact: { name: "Alain Pro", household_id: case_household.id } }

      expect(plombier.reload).to have_attributes(name: "Alain Pro", household_id: gite.id)
    end

    it "stays a 404 for a household out of the account's scope" do
      get contact_path(create(:contact, household: stranger))

      expect(response).to have_http_status(:not_found)
    end

    it "answers 404 for the address of a household where the account is a guest" do
      get contact_path(create(:contact, household: paul))

      expect(response).to have_http_status(:not_found)
    end

    it "says nothing of the household for a single address book" do
      solo = create(:user, :with_household)
      lulu = create(:contact, household: solo.households.sole, name: "Snack Lulu")
      delete session_path
      post session_path, params: { email: solo.email, password: "passwordpassword" }

      get contact_path(lulu)

      expect(response.parsed_body.at_css("span.bg-sheet, span.bg-ink")).to be_nil
    end
  end

  describe "a new address" do
    let(:valid_contact) { { contact: { name: "Dr Payet", category: "health" } } }

    it "goes to the active household by default, which the account may choose among the households it can add to" do
      select_household(gite)

      get new_contact_path

      select = response.parsed_body.at_css("select[name=household_id]")
      expect(select.css("option").map { |option| option.text }).to eq([ "La Case", "Le Gîte" ])
      expect(select.at_css("option[selected]").text).to eq("Le Gîte")
    end

    it "goes to the first household by name where the account may add one, when the active one is a guest one" do
      select_household(paul)

      get new_contact_path

      expect(response.parsed_body.at_css("select[name=household_id] option[selected]").text).to eq("La Case")
    end

    it "has no household field without a choice" do
      solo = create(:user, :with_household)
      create(:household_member, user: solo, household: paul, role: :guest)
      delete session_path
      post session_path, params: { email: solo.email, password: "passwordpassword" }

      get new_contact_path

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body.at_css("select")).to be_nil
    end

    it "creates the address in the household chosen" do
      post contacts_path, params: valid_contact.merge(household_id: gite.id)

      expect(response).to redirect_to(contacts_path)
      expect(gite.contacts.pluck(:name)).to eq([ "Dr Payet" ])
    end

    it "creates it in the active household without any choice" do
      select_household(gite)

      post contacts_path, params: valid_contact

      expect(gite.contacts.pluck(:name)).to eq([ "Dr Payet" ])
    end

    it "creates it in the first household where the account may, when the active one is a guest one" do
      select_household(paul)

      post contacts_path, params: valid_contact

      expect(case_household.contacts.pluck(:name)).to eq([ "Dr Payet" ])
      expect(paul.contacts).to be_empty
    end

    it "shows the household chosen again when the address is refused" do
      post contacts_path, params: { contact: { name: "", category: "other" }, household_id: gite.id }

      expect(response).to have_http_status(:unprocessable_content)
      expect(response.parsed_body.at_css("select[name=household_id] option[selected]").text).to eq("Le Gîte")
    end

    it "answers 403 for a household where the account is a guest" do
      post contacts_path, params: valid_contact.merge(household_id: paul.id)

      expect(response).to have_http_status(:forbidden)
      expect(Contact.count).to eq(0)
    end

    it "answers 404 for a household out of the account's scope" do
      post contacts_path, params: valid_contact.merge(household_id: stranger.id)

      expect(response).to have_http_status(:not_found)
      expect(Contact.count).to eq(0)
    end

    it "answers 404, not 500, for a household sent as a list" do
      post contacts_path, params: valid_contact.merge(household_id: [ gite.id ])

      expect(response).to have_http_status(:not_found)
    end

    it "answers 403 when the only household of the account is one where it is a guest" do
      lone = create(:user)
      create(:household_member, user: lone, household: stranger, role: :guest)
      create(:household_member, user: lone, household: paul, role: :member)
      delete session_path
      post session_path, params: { email: lone.email, password: "passwordpassword" }
      post household_selection_path(stranger)

      post contacts_path, params: valid_contact.merge(household_id: stranger.id)

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "the place search of a new address" do
    before { Places.client.enabled = true }

    let(:session_token) { "0b7e4a52-0c1e-4b5e-9a39-1f6d5f7c9a10" }

    def suggest(household_id: nil)
      get contacts_place_suggestions_path, params: { q: "chez lulu", session: session_token, household_id: }.compact
    end

    it "counts the household chosen in the form" do
      suggest(household_id: gite.id)

      expect(response).to have_http_status(:ok)
      expect(PlacesUsage.where(household: gite)).to exist
      expect(PlacesUsage.where(household: case_household)).not_to exist
    end

    it "uses the household of a new address by default" do
      select_household(paul)

      suggest

      expect(PlacesUsage.where(household: case_household)).to exist
    end

    it "answers 404, not 500, for a household sent as a list, and falls back on the default one when blank" do
      suggest(household_id: [ gite.id ])
      expect(response).to have_http_status(:not_found)

      get contacts_place_suggestions_path, params: { q: "chez lulu", session: session_token, household_id: "" }
      expect(response).to have_http_status(:ok)
      expect(PlacesUsage.where(household: case_household)).to exist
    end

    it "answers 403 for a household where the account is a guest and 404 out of scope" do
      suggest(household_id: paul.id)
      expect(response).to have_http_status(:forbidden)

      suggest(household_id: stranger.id)
      expect(response).to have_http_status(:not_found)
    end
  end

  describe "the place search block of the new address form" do
    before { Places.client.enabled = true }

    it "is shown when the default household is capped but another one offered has quota" do
      5.times { PlacesUsage.record_suggestions_call!(case_household) }

      get new_contact_path

      expect(response.parsed_body.at_css("#place-search-input")).to be_present
    end

    it "is hidden when every household offered is capped" do
      5.times do
        PlacesUsage.record_suggestions_call!(case_household)
        PlacesUsage.record_suggestions_call!(gite)
      end

      get new_contact_path

      expect(response.parsed_body.at_css("#place-search-input")).to be_nil
    end
  end
end
