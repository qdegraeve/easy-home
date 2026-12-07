require "rails_helper"

# A guest given "Liste de courses" (docs/conception/liste-de-courses.md, § 4): they use the list during their period,
# never manage the stores; without it, or after their period, the list stays closed.
RSpec.describe "Shopping list for a guest", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household) }
  let!(:manager) { create(:household_member, household:, role: :manager) }
  let(:guest) { create(:household_member, household:, role: :guest) }
  let(:leclerc) { create(:store, household:, name: "Leclerc") }

  def give(**access)
    Members::SetGuestAccess.new.call(member: guest, params: access)
    post session_path, params: { email: guest.user.email, password: "passwordpassword" }
  end

  def page
    response.parsed_body
  end

  it "lets a guest given the list see it, add, check and place articles, with the stores of the household" do
    milk = create(:shopping_item, household:, name: "Lait")
    leclerc
    give(shopping_access: "1")

    get shopping_items_path
    expect(response).to have_http_status(:ok)
    expect(page.css("nav[aria-label=Sections] a").map { |tab| tab.text.squish }).to include("Courses")
    expect(page.css("nav[aria-label=Magasins] a").map { |chip| chip.text.squish }).to eq([ "Tout", "Leclerc" ])
    expect(page.at_css("a[href='#{stores_path}']")).to be_nil

    post shopping_items_path, params: { shopping_item: { name: "Bière" } }
    post shopping_item_check_path(milk)
    beer = household.shopping_items.find_by(name: "Bière")
    patch shopping_item_placement_path(beer), params: { store_id: leclerc.id }
    expect(beer.reload).to have_attributes(added_by: guest.user, store: leclerc)
    expect(milk.reload.checked_by).to eq(guest.user)

    post shopping_clearance_path
    expect(milk.reload.cleared_at).to be_present
  end

  it "never lets a guest manage the stores, even given the list" do
    give(shopping_access: "1")

    get stores_path
    expect(response).to have_http_status(:forbidden)
    post stores_path, params: { store: { name: "Leclerc" } }
    expect(response).to have_http_status(:forbidden)
    delete store_path(leclerc)
    expect(response).to have_http_status(:forbidden)
    expect(household.stores).to eq([ leclerc ])
  end

  it "keeps the list closed to a guest without it, given everything else, and after the period of one given it" do
    create(:shopping_item, household:, name: "Lait")
    give(full_access: "1")
    get shopping_items_path
    expect(response).to have_http_status(:forbidden)

    give(shopping_access: "1", ends_on: "2026-12-10")
    travel_to(Time.zone.parse("2026-12-10 10:00")) do
      get shopping_items_path
      expect(response).to have_http_status(:ok)
    end
    travel_to(Time.zone.parse("2026-12-11 10:00")) do
      get shopping_items_path
      expect(response).to have_http_status(:forbidden)
      expect(page.at_css("main").text).not_to include("Lait")
    end
  end
end
