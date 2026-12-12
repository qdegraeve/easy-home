require "rails_helper"

RSpec.describe MailerHelper, type: :helper do
  describe "#mail_tile" do
    it "is a cell of the ink, its drawing in the bottom right corner" do
      tile = Nokogiri::HTML.fragment(helper.mail_tile(:pink, :cart, 56, width: "20%", height: 88)).at_css("td")

      expect(tile.to_h).to include("bgcolor" => "#ff7cc4", "align" => "right", "valign" => "bottom", "height" => "88")
      expect(tile.at_css("img").to_h).to include("alt" => "Chariot", "width" => "56", "aria-hidden" => "true")
    end

    it "refuses an ink the e-mails do not have" do
      expect { helper.mail_tile(:navy, :cart, 56, width: "20%", height: 88) }.to raise_error(KeyError)
    end
  end
end
