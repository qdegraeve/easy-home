require "rails_helper"

RSpec.describe PasswordsMailer, type: :mailer do
  describe "#reset" do
    let(:user) { create(:user) }
    let(:mail) { described_class.reset(user) }

    it "sends a French reset email to the user" do
      expect(mail.to).to eq([ user.email ])
      expect(mail.subject).to eq("Réinitialisation de ton mot de passe")
      expect(mail.text_part.body.to_s).to include("Ce lien expire dans")
    end

    it "is dressed as the posters: its title on the pink band, a button to the form" do
      html = Nokogiri::HTML(mail.html_part.body.to_s)

      expect(html.at_css("h1").text.squish).to eq("Nouveau mot de passe")
      expect(html.at_css("td[style*='#ff7cc4']")).to be_present
      button = html.at_css("a", text: "Choisir un mot de passe")
      expect(button["href"]).to start_with("http://example.com/passwords/")
      expect(button["href"]).to end_with("/edit")
      expect(mail.text_part.body.to_s).to include(button["href"], "Ignore cet e-mail")
    end

    it "is sent from the address of MAIL_FROM, read when the email is built" do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with("MAIL_FROM", anything).and_return("Easy Home <no-reply@mail.example.org>")

      expect(mail.from).to eq([ "no-reply@mail.example.org" ])
      expect(mail[:from].display_names).to eq([ "Easy Home" ])
    end

    it "falls back to a placeholder sender without MAIL_FROM (development, tests, image build)" do
      allow(ENV).to receive(:fetch).and_call_original
      allow(ENV).to receive(:fetch).with("MAIL_FROM", anything) { |_name, default| default }

      expect(mail.from).to eq([ "no-reply@example.com" ])
    end
  end
end
