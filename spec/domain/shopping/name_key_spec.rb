require "rails_helper"

RSpec.describe Shopping::NameKey do
  # The same examples are checked in JavaScript for the autocomplete: both must give the same key.
  it "ignores case, accents, ligatures and extra spaces" do
    examples = JSON.parse(file_fixture("shopping_name_keys.json").read)

    expect(examples.map { |name, _| described_class.call(name) }).to eq(examples.map(&:last))
  end
end
