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
      expect(avatar["class"]).to include(ApplicationHelper::AVATAR_COLORS[7 % 6])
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
end
