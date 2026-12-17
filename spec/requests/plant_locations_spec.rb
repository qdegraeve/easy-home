require "rails_helper"

RSpec.describe "Plant locations", type: :request do
  let(:household) { create(:household) }
  let(:user) { create(:household_member, household:, role: :member).user }
  let(:terrasse) { create(:location, household:, name: "Terrasse") }
  let(:salon) { create(:location, household:, name: "Salon") }
  let(:plant) { create(:plant, household:, name: "Basilic", location: terrasse) }

  def sign_in(user)
    post session_path, params: { email: user.email, password: "passwordpassword" }
  end

  describe "PATCH /plants/:plant_id/location" do
    it "moves the plant to another location and goes back to the list" do
      sign_in(user)

      patch plant_location_path(plant), params: { location_id: salon.id }

      expect(plant.reload.location).to eq(salon)
      expect(response).to redirect_to(plants_path)
      expect(response).to have_http_status(:see_other)
      expect(flash[:notice]).to eq("« Basilic » déplacée : Salon.")
    end

    it "takes the plant out of its location when none is given" do
      sign_in(user)

      patch plant_location_path(plant), params: { location_id: "" }

      expect(plant.reload.location).to be_nil
      expect(flash[:notice]).to eq("« Basilic » déplacée : Sans emplacement.")
    end

    it "does not move the plant to the location of another household" do
      sign_in(user)

      patch plant_location_path(plant), params: { location_id: create(:location).id }

      expect(response).to have_http_status(:not_found)
      expect(plant.reload.location).to eq(terrasse)
    end

    it "refuses a guest, even one the plant is opened to" do
      guest = create(:household_member, household:, role: :guest)
      Members::SetGuestAccess.new.call(member: guest, params: { subjects: [ "Plant:#{plant.id}" ] })
      sign_in(guest.user)

      patch plant_location_path(plant), params: { location_id: salon.id }

      expect(response).to have_http_status(:forbidden)
      expect(plant.reload.location).to eq(terrasse)
    end

    it "does not find the plant of another household" do
      sign_in(user)

      patch plant_location_path(create(:plant)), params: { location_id: salon.id }

      expect(response).to have_http_status(:not_found)
    end
  end
end
