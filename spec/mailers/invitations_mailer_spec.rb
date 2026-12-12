require "rails_helper"

RSpec.describe InvitationsMailer, type: :mailer do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-12-12 10:00")) { example.run } }

  def html(mail)
    Nokogiri::HTML(mail.html_part.body.to_s)
  end

  describe "#invite" do
    let(:invitation) { create(:invitation, email: "camille@example.com") }
    let(:mail) { described_class.invite(invitation, invitation.token) }

    it "is dressed as the posters: the household on the green band, one button to the link, until when" do
      invitation.household_member.household.update!(name: "La case")
      url = "http://example.com/invitations/#{invitation.token}"

      expect(mail.to).to eq([ "camille@example.com" ])
      expect(html(mail).at_css("h1").text.squish).to eq("Rejoindre La case")
      expect(html(mail).at_css("td[style*='#35c781']")).to be_present
      expect(html(mail).at_css("a", text: "Rejoindre La case")["href"]).to eq(url)
      expect(html(mail).text.squish).to include("Ce lien sert une seule fois, jusqu'au 19 décembre 2026.")
      expect(mail.text_part.body.to_s).to include(url, "jusqu'au 19 décembre 2026.")
    end

    it "escapes the names typed by the users, and says Quelqu'un without inviter" do
      invitation.household_member.household.update!(name: "<b>Chez \"nous\" & co</b>")
      invitation.update!(created_by: nil)

      body = mail.html_part.body.to_s
      expect(body).not_to include("<b>Chez")
      expect(html(mail).at_css("h1").text.squish).to eq("Rejoindre <b>Chez \"nous\" & co</b>")
      expect(html(mail).text.squish).to include("Quelqu'un t'invite à rejoindre")
    end
  end

  describe "#sponsor" do
    it "welcomes to Easy Home with one button to create the account" do
      invitation = create(:invitation, :sponsorship)
      mail = described_class.sponsor(invitation, invitation.token)

      expect(html(mail).at_css("h1").text.squish).to eq("Bienvenue sur Easy Home")
      expect(html(mail).at_css("a", text: "Créer mon compte")["href"])
        .to eq("http://example.com/invitations/#{invitation.token}")
      expect(mail.text_part.body.to_s).to include("http://example.com/invitations/#{invitation.token}", "décembre")
    end
  end
end
