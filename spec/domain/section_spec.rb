require "rails_helper"

RSpec.describe Section do
  it "orders every section on the computer wall, each once" do
    expect(Section::LARGE_ORDER).to match_array(Section.all.map(&:key))
  end
end
