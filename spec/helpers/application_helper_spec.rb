require "rails_helper"

RSpec.describe ApplicationHelper, type: :helper do
  describe "#names_sentence" do
    it "lists up to three names, then the first two and how many others" do
      expect(helper.names_sentence(%w[Basilic])).to eq("Basilic")
      expect(helper.names_sentence(%w[Basilic Citronnier])).to eq("Basilic et Citronnier")
      expect(helper.names_sentence(%w[Basilic Citronnier Menthe])).to eq("Basilic, Citronnier et Menthe")
      expect(helper.names_sentence(%w[Basilic Citronnier Menthe Thym])).to eq("Basilic, Citronnier et 2 autres")
      expect(helper.names_sentence(%w[A B C D E])).to eq("A, B et 3 autres")
    end
  end

  describe "#avatar" do
    it "shows the initial of the person, hidden from screen readers, always in the same color for them" do
      lea = build_stubbed(:user, name: "léa", id: 7)

      avatar = Nokogiri::HTML.fragment(helper.avatar(lea)).at_css("span")

      expect(avatar.text).to eq("L")
      expect(avatar["aria-hidden"]).to eq("true")
      expect(avatar["data-ink"]).to eq("green")
      expect(helper.avatar(lea)).to eq(helper.avatar(lea))
    end
  end

  describe "#task_domain" do
    it "colors a task by its subject: the house, a plant, the pool or another equipment" do
      expect(helper.task_domain(build_stubbed(:task, subject: nil))).to eq(:house)
      expect(helper.task_domain(build_stubbed(:task, subject: build_stubbed(:plant)))).to eq(:plants)
      expect(helper.task_domain(build_stubbed(:task, subject: build_stubbed(:equipment, kind: "pool")))).to eq(:pool)
      expect(helper.task_domain(build_stubbed(:task, subject: build_stubbed(:equipment, kind: "car")))).to eq(:gear)
    end
  end

  describe "#task_tile" do
    it "keeps the colour of the domain for a task that must not be missed, with a red mark said to screen readers" do
      bins = build_stubbed(
        :task, subject: nil, template_key: nil, title: "Sortir la poubelle grise", importance: :critical
      )

      tile = Capybara.string(helper.task_tile(bins))

      expect(tile).to have_css("span[data-ink=lilac] svg[data-drawing=bin]")
      expect(tile).to have_css("span.bg-danger svg[data-icon=triangle-alert][aria-label='À ne pas rater']")
    end

    it "shows the plant or the equipment of a task, whatever its title; draws the title of a task about nothing" do
      title = "Sortir la poubelle grise"
      plant = create(:plant)
      create(:photo, plant:)

      expect(Capybara.string(helper.task_tile(build_stubbed(:task, subject: plant, title:))))
        .to have_css("span[data-ink=green] img[aria-hidden=true]")
      expect(Capybara.string(helper.task_tile(build_stubbed(:task, subject: create(:plant), title:))))
        .to have_css("span[data-ink=green] svg[data-drawing=monstera]")
      expect(Capybara.string(helper.task_tile(build_stubbed(:task, subject: create(:equipment, kind: "pool"), title:))))
        .to have_css("span[data-ink=sky] svg[data-drawing=pool]")
      expect(Capybara.string(helper.task_tile(build_stubbed(:task, subject: nil, template_key: nil, title:))))
        .to have_css("span[data-ink=lilac] svg[data-drawing=bin]")
    end

    it "has no mark for another task, and greys a row out on demand" do
      task = build_stubbed(:task, subject: nil, template_key: nil, importance: :flexible)

      expect(Capybara.string(helper.task_tile(task))).to have_no_css("span.bg-danger")
      expect(Capybara.string(helper.task_tile(task, domain: :neutral)))
        .to have_css("span[data-ink=cream]")
    end
  end
end
