require "rails_helper"

# The gallery of the components: each brick shows all its variants, by day and by night, and none is missing.
RSpec.describe "Component gallery", type: :request do
  it "shows every brick that can be seen alone" do
    bricks = Rails.root.glob("app/components/ui/*_component.rb").map { |path| path.basename("_component.rb").to_s }
    previews = Rails.root.glob("spec/components/previews/ui/*_component_preview.rb").map do |path|
      path.basename("_component_preview.rb").to_s
    end

    expect(previews).to match_array(bricks - [ "clickable" ])
  end

  ViewComponent::Preview.all.each do |preview|
    preview.examples.each do |example|
      it "shows #{preview.preview_name}/#{example}, by day and by night" do
        get "/rails/view_components/#{preview.preview_name}/#{example}"
        expect(response).to have_http_status(:ok)
        expect(response.body).to include('data-theme="posters"')

        get "/rails/view_components/#{preview.preview_name}/#{example}", params: { theme: "posters-night" }
        expect(response.body).to include('data-theme="posters-night"')
      end
    end
  end
end
