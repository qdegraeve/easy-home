require "rails_helper"

RSpec.describe "A field refused", type: :request do
  it "is marked as invalid, without the wrapper of Rails which would break the layout" do
    user = create(:household_member, role: :member).user
    post session_path, params: { email: user.email, password: "passwordpassword" }

    post equipment_index_path, params: { equipment: { name: "a" * 101, kind: "other" } }

    page = Nokogiri::HTML(response.body)
    expect(page.at_css("input[name='equipment[name]']")["aria-invalid"]).to eq("true")
    expect(page.at_css("input[name='equipment[kind]']")).to be_present
    expect(page.css(".field_with_errors")).to be_empty
  end
end
