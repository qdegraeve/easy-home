require "rails_helper"

RSpec.describe CompleteButtonComponent, type: :component do
  it "posts what is done, named after its task" do
    render_inline(
      described_class.new(
        url: "/completions",
        label: "Fait : Arroser",
        params: { occurrence_ids: [ 3, 5 ], return_to: "/" }
      )
    )

    form = page.find("form[action='/completions'][method='post']")
    expect(form).to have_css("button[aria-label='Fait : Arroser']")
    expect(form.all("input[name='occurrence_ids[]']", visible: :all).map(&:value)).to eq([ "3", "5" ])
    expect(form.find("input[name='return_to']", visible: :all).value).to eq("/")
  end
end
