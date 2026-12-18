require "rails_helper"

# "Ajouter aux courses" from the sheet of a task (docs/conception/liste-de-courses.md, § 8): its name by default,
# changeable, then back to the task.
RSpec.describe "Adding to the shopping list from a task", type: :request do
  let(:user) { create(:user, :with_household) }
  let(:household) { user.households.sole }
  let(:task) { create(:task, household:, title: "Sel du lave-vaisselle") }

  before { post session_path, params: { email: user.email, password: "passwordpassword" } }

  it "proposes the name of the task, adds what is typed, and comes back to the task" do
    get task_path(task)
    field = response.parsed_body.at_css("input[name='shopping_item[name]']")
    expect(field["value"]).to eq("Sel du lave-vaisselle")

    post shopping_items_path, params: { shopping_item: { name: "Sel lave-vaisselle" }, return_to: task_path(task) }

    expect(response).to redirect_to(task_path(task))
    expect(flash[:notice]).to eq("« Sel lave-vaisselle » ajouté aux courses.")
    expect(household.shopping_items.pluck(:name)).to eq([ "Sel lave-vaisselle" ])
  end

  it "offers it only for a task of the household whose list is shown (a prefetch does not switch household)" do
    other = create(:household_member, user:, household: create(:household, name: "Zone atelier")).household
    elsewhere = create(:task, household: other, title: "Huile")

    get task_path(elsewhere), headers: { "X-Sec-Purpose" => "prefetch" }

    expect(response).to have_http_status(:ok)
    expect(response.parsed_body.at_css("input[name='shopping_item[name]']")).to be_nil
  end

  it "never goes back to another site" do
    post shopping_items_path, params: { shopping_item: { name: "Sel" }, return_to: "//example.com" }

    expect(response).to redirect_to(shopping_items_path)
  end
end
