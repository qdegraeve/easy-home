require "rails_helper"

RSpec.describe Section do
  it "orders every section on the computer wall, each once" do
    expect(Section::LARGE_ORDER).to match_array(Section.all.map(&:key))
  end

  it "puts Cuisine right after Maison, so that the phone wall puts it under Agenda and Plantes" do
    keys = Section.all.map(&:key)

    expect(keys[keys.index(:house) + 1]).to eq(:kitchen)
  end

  it "gives every section an ink known to Ui::Inks" do
    expect(Section.all.map(&:ink) - Ui::Inks::NAMES).to be_empty
  end

  it "shows the whole community only in the sections of research, Cuisine and Adresses" do
    across = Section.all.select(&:across_households).map(&:key)

    expect(across).to contain_exactly(:kitchen, :addresses)
  end
end
