require "rails_helper"

RSpec.describe Ui::MarkComponent, type: :component do
  it "wears its ink, or the red of what is late" do
    render_inline(described_class.new(ink: :green))
    expect(page).to have_css("[data-ink=green]")

    render_inline(described_class.new(state: :late))
    expect(page).to have_css(".bg-danger")
  end

  it "refuses an ink or a state it does not know" do
    expect { described_class.new(ink: :red) }.to raise_error(ArgumentError, /Unknown ink :red/)
    expect { described_class.new(state: :someday) }.to raise_error(KeyError)
  end
end
