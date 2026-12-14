require "rails_helper"

RSpec.describe Contact do
  describe "url" do
    it "accepts http and https links, and strips blanks around them" do
      expect(build(:contact, url: "  https://example.com/menu ")).to be_valid
      expect(build(:contact, url: "http://example.com")).to be_valid
      expect(build(:contact, url: "https://example.com").tap(&:validate).url).to eq("https://example.com")
    end

    it "keeps a blank link empty" do
      expect(build(:contact, url: "  ").tap(&:validate).url).to be_nil
    end

    it "refuses any other scheme, as it ends up in a href" do
      [ "javascript:alert(1)", "JavaScript:alert(1)", "data:text/html,x", "ftp://example.com", "example.com",
        "https://", "http://exa mple.com" ].each do |url|
        contact = build(:contact, url:)

        expect(contact).not_to be_valid, "#{url} should be refused"
        expect(contact.errors[:url]).to eq([ "doit commencer par http:// ou https://" ])
      end
    end
  end

  it "needs a name and a category of the catalogue" do
    expect(build(:contact, name: " ")).not_to be_valid
    expect(build(:contact, category: "unknown")).not_to be_valid
    expect(build(:contact, category: "restaurants")).to be_valid
  end

  it "shows a category gone from the catalogue as Autre" do
    contact = build(:contact, category: "gone")

    expect(contact.category_info.key).to eq("other")
  end

  it "dials the phone without its spaces, dots and dashes" do
    expect(build(:contact, phone: "0262 12.34-56").dialable_phone).to eq("0262123456")
  end

  it "summarizes its notes by their first line" do
    contact = build(:contact, notes: "Médecin généraliste\nLundi au vendredi")

    expect(contact.notes_summary).to eq("Médecin généraliste")
    expect(build(:contact, notes: nil).notes_summary).to eq("")
  end
end
