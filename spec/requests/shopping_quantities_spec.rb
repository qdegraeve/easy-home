require "rails_helper"

# The quantity of an article, typed in its row of the list ("2", "500 g"), saved in the background.
RSpec.describe "Shopping item quantities", type: :request do
  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }
  let(:milk) { create(:shopping_item, household:, name: "Lait", quantity: "2") }

  def sign_in(as = user)
    post session_path, params: { email: as.email, password: "passwordpassword" }
  end

  def save(quantity, item = milk)
    patch shopping_item_quantity_path(item), params: { quantity: }, headers: { "X-Background-Submit" => "1" }
  end

  it "saves the quantity typed, empties it, and refuses one too long" do
    sign_in

    expect { save(" 500 g ") }.to refresh_the_list_of(household)
    expect(response).to have_http_status(:no_content)
    expect(milk.reload.quantity).to eq("500 g")

    save("")
    expect(milk.reload.quantity).to be_nil

    save("x" * 40)
    expect(milk.reload.quantity).to be_nil
    expect(flash[:alert]).to eq("Quantité est trop long (pas plus de 30 caractères)")

    patch shopping_item_quantity_path(milk), params: { quantity: { nested: "1" } }
    expect(response).to redirect_to(shopping_items_path)
    expect(milk.reload.quantity).to be_nil
  end

  it "is open to a guest given the list, never to another household" do
    guest = create(:household_member, household:, role: :guest, guest_shopping_access: true).user
    sign_in(guest)
    save("3")
    expect(milk.reload.quantity).to eq("3")

    sign_in(create(:user, :with_household))
    save("9")
    expect(response).to have_http_status(:not_found)
    expect(milk.reload.quantity).to eq("3")
  end
end
