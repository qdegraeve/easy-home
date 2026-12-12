require "rails_helper"

RSpec.describe Ui::TagComponent, type: :component do
  it "wears its ink" do
    render_inline(described_class.new(ink: :green)) { "Arroser" }

    expect(page).to have_css("[data-ink=green]", text: "Arroser")
  end

  it "holds on one line when small" do
    render_inline(described_class.new(size: :sm)) { "Arroser" }

    expect(page).to have_css(".line-clamp-1", text: "Arroser")
  end

  it "refuses an ink or a state it does not know" do
    expect { described_class.new(ink: :red) }.to raise_error(ArgumentError, /Unknown ink :red/)
    expect { described_class.new(size: :huge) }.to raise_error(KeyError)
    expect { described_class.new(state: :someday) }.to raise_error(KeyError)
  end
end
