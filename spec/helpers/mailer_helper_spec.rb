require "rails_helper"

RSpec.describe MailerHelper, type: :helper do
  describe "#mail_ink" do
    it "is the ink an e-mail chose" do
      helper.content_for(:mail_ink, "pink")

      expect(helper.mail_ink).to eq(background: "#ff7cc4", text: "#141f6b")
    end

    it "says so when an e-mail chose none" do
      expect { helper.mail_ink }.to raise_error(ArgumentError, /An e-mail sets its ink/)
    end
  end
end
