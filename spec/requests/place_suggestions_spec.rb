require "rails_helper"

# "Retrouver l'adresse" (ADR 0030): the places Google suggests, then the chosen one, for the address form. No key, no
# search; members only; the input is checked before Google sees it; rate limit and monthly cap protect the quota.
RSpec.describe "Place suggestions", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }
  let(:session_token) { "0b7e4a52-0c1e-4b5e-9a39-1f6d5f7c9a10" }
  let(:fake) { Places.client }

  before do
    fake.enabled = true
    Contacts::PlaceSuggestionsController::RATE_LIMIT_STORE.clear
  end

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def suggest(query: "chez lulu", session: session_token)
    get contacts_place_suggestions_path, params: { q: query, session: }
  end

  def details(id: "place-lulu", session: session_token)
    get contacts_place_suggestion_path(id), params: { session: }
  end

  describe "suggestions" do
    it "lists the places found for what is typed, as choices" do
      sign_in

      suggest

      expect(response).to have_http_status(:ok)
      option = response.parsed_body.at_css("[role=option]")
      expect(option.text.squish).to eq("Snack Chez Lulu Saint-Denis")
      expect(option["data-place-search-id-param"]).to eq("place-lulu")
      expect(response.parsed_body.at_css("[data-status]")["data-status"]).to eq("1 lieu trouvé")
      expect(fake.suggest_calls.sole).to include(query: "chez lulu", session_token:)
    end

    it "biases the search towards the position of the house" do
      household.update!(latitude: -20.9, longitude: 55.45)
      sign_in

      suggest

      expect(fake.suggest_calls.sole).to include(latitude: -20.9, longitude: 55.45)
    end

    it "says so when nothing is found" do
      sign_in

      suggest(query: "zzzzz")

      expect(response.body).to include("Aucun lieu trouvé")
      expect(response.parsed_body.at_css("[data-status]")["data-status"]).to eq("Aucun lieu trouvé")
    end

    it "does not exist without a key" do
      fake.enabled = false
      sign_in

      suggest

      expect(response).to have_http_status(:not_found)
      expect(fake.suggest_calls).to be_empty
    end

    it "redirects nobody: an expired session answers 401" do
      suggest

      expect(response).to have_http_status(:unauthorized)
    end

    it "refuses a guest, even given everything" do
      guest = create(:household_member, household:, role: :guest, guest_full_access: true).user
      sign_in(guest)

      suggest

      expect(response).to have_http_status(:forbidden)
      expect(fake.suggest_calls).to be_empty
    end

    it "never passes junk to Google: short or long query, bad session token" do
      sign_in

      suggest(query: "ch")
      expect(response).to have_http_status(:unprocessable_content)
      suggest(query: "c" * 101)
      expect(response).to have_http_status(:unprocessable_content)
      suggest(session: "not-a-uuid")
      expect(response).to have_http_status(:unprocessable_content)
      suggest(session: "")
      expect(response).to have_http_status(:unprocessable_content)

      expect(fake.suggest_calls).to be_empty
    end

    it "answers 429 past 30 suggestions a minute, per user" do
      allow(Rails.configuration.x.places).to receive(:monthly_suggestions_limit).and_return(1_000)
      sign_in

      30.times { suggest }
      expect(response).to have_http_status(:ok)
      suggest
      expect(response).to have_http_status(:too_many_requests)
      expect(fake.suggest_calls.size).to eq(30)

      other = create(:user, :with_household)
      sign_in(other)
      suggest
      expect(response).to have_http_status(:ok)
    end

    it "counts each call made to Google, and only those" do
      sign_in

      suggest
      suggest(query: "zzzzz")
      suggest(query: "ch")
      suggest(session: "nope")
      fake.enabled = false
      suggest

      expect(PlacesUsage.sole.suggestions_count).to eq(2)
      expect(fake.suggest_calls.size).to eq(2)
    end

    it "does not count a visitor, a guest or a call without a key" do
      suggest
      guest = create(:household_member, household:, role: :guest, guest_full_access: true).user
      sign_in(guest)
      suggest

      expect(PlacesUsage.count).to eq(0)
    end

    it "is refused once the household used up its suggestions of the month, until the next" do
      5.times { PlacesUsage.record_suggestions_call!(household) }
      sign_in

      suggest
      expect(response).to have_http_status(:forbidden)
      expect(fake.suggest_calls).to be_empty
      expect(PlacesUsage.sole.suggestions_count).to eq(5)

      travel_to(1.month.from_now) { suggest }
      expect(response).to have_http_status(:ok)
    end

    it "is refused once the household used up its details of the month" do
      3.times { PlacesUsage.record_details_call!(household) }
      sign_in

      suggest

      expect(response).to have_http_status(:forbidden)
      expect(fake.suggest_calls).to be_empty
    end
  end

  describe "details" do
    it "answers the fields of the chosen place and counts one call" do
      sign_in

      details

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body).to eq(
        "name" => "Snack Chez Lulu",
        "phone" => "0262 12 34 56",
        "address" => "12 Rue des Exemples, 97400 Ville-Exemple",
        "url" => "https://example.com/lulu",
        "category" => "restaurants"
      )
      expect(fake.details_calls.sole).to eq(place_id: "place-lulu", session_token:)
      expect(PlacesUsage.sole).to have_attributes(household:, month: Time.zone.today.beginning_of_month, details_count: 1)
    end

    it "does not exist without a key" do
      fake.enabled = false
      sign_in

      details

      expect(response).to have_http_status(:not_found)
      expect(PlacesUsage.count).to eq(0)
    end

    it "refuses a guest, even given everything" do
      guest = create(:household_member, household:, role: :guest, guest_full_access: true).user
      sign_in(guest)

      details

      expect(response).to have_http_status(:forbidden)
      expect(fake.details_calls).to be_empty
    end

    it "never passes junk to Google: bad session token or place id" do
      sign_in

      details(session: "nope")
      expect(response).to have_http_status(:unprocessable_content)
      details(id: "short")
      expect(response).to have_http_status(:unprocessable_content)
      details(id: "place with spaces")
      expect(response).to have_http_status(:unprocessable_content)

      expect(fake.details_calls).to be_empty
      expect(PlacesUsage.count).to eq(0)
    end

    it "answers 429 past 10 details a minute" do
      allow(Rails.configuration.x.places).to receive(:monthly_details_limit).and_return(1_000)
      sign_in

      10.times { details }
      expect(response).to have_http_status(:ok)
      details
      expect(response).to have_http_status(:too_many_requests)
      expect(fake.details_calls.size).to eq(10)
    end

    it "refuses the details once the monthly cap is reached, and counts only the calls to Google" do
      sign_in

      3.times { details }
      expect(PlacesUsage.sole.details_count).to eq(3)

      details
      expect(response).to have_http_status(:forbidden)
      expect(fake.details_calls.size).to eq(3)
      expect(PlacesUsage.sole.details_count).to eq(3)
    end

    it "starts again the next month" do
      3.times { PlacesUsage.record_details_call!(household) }
      sign_in

      travel_to(1.month.from_now) { details }

      expect(response).to have_http_status(:ok)
    end

    it "counts a call Google could not answer, and says so with a 502" do
      fake.failing = true
      sign_in

      details

      expect(response).to have_http_status(:bad_gateway)
      expect(PlacesUsage.sole.details_count).to eq(1)
    end
  end

  describe "the form" do
    it "shows the search block for a new address when the key is set" do
      sign_in

      get new_contact_path

      page = response.parsed_body
      expect(page.at_css("form[data-controller=place-search]")).to be_present
      expect(page.at_css("input[role=combobox]")).to be_present
      expect(page.text).to include("Tape le nom : on remplit le téléphone, l'adresse et le site.")
      expect(page.text).to include("ou remplis toi-même")
    end

    it "hides the block without a key" do
      fake.enabled = false
      sign_in

      get new_contact_path

      page = response.parsed_body
      expect(page.at_css("[data-controller=place-search]")).to be_nil
      expect(page.text).not_to include("Retrouver l'adresse")
      expect(page.at_css("input[name='contact[name]']")).to be_present
    end

    it "hides the block once the monthly cap is reached, until next month" do
      3.times { PlacesUsage.record_details_call!(household) }
      sign_in

      get new_contact_path
      expect(response.parsed_body.at_css("[data-controller=place-search]")).to be_nil

      travel_to(1.month.from_now) { get new_contact_path }
      expect(response.parsed_body.at_css("[data-controller=place-search]")).to be_present
    end

    it "hides the block once the monthly suggestions are used up" do
      5.times { PlacesUsage.record_suggestions_call!(household) }
      sign_in

      get new_contact_path

      expect(response.parsed_body.at_css("[data-controller=place-search]")).to be_nil
    end

    it "does not offer the search to change an address" do
      contact = create(:contact, household:)
      sign_in

      get edit_contact_path(contact)

      expect(response.parsed_body.at_css("[data-controller=place-search]")).to be_nil
    end
  end
end
