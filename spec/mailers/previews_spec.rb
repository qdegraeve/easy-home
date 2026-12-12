require "rails_helper"
require Rails.root.join("spec/mailers/previews/invitations_mailer_preview")
require Rails.root.join("spec/mailers/previews/passwords_mailer_preview")

# The previews of /rails/mailers in development: each one renders, from records built in memory, saving nothing.
RSpec.describe "Mailer previews", type: :mailer do
  it "renders every e-mail of every preview, with its title and its text, without saving anything" do
    [ InvitationsMailerPreview, PasswordsMailerPreview ].each do |preview|
      preview.emails.each do |email|
        mail = nil
        expect { mail = preview.call(email) }.not_to change { [ Invitation.count, User.count, Household.count ] }

        html = Nokogiri::HTML(mail.html_part.body.to_s)
        expect(html.at_css("h1").text).to be_present
        expect(mail.text_part.body.to_s).to be_present
        # Framed as the wall: the logo and seven drawings, at a full address (a mail client has no page to start from).
        expect(html.css("img").map { |image| image["src"] }).to all(start_with("http://example.com/assets/mail/"))
        expect(html.css("img").size).to eq(8)
        # Sized, so that a client lays the bands out before the drawings arrive, or without them.
        expect(html.css("img").map { |image| [ image["width"], image["height"] ] }).to all(all(be_present))
        expect(html.at_css("img")["alt"]).to eq("Logo Easy Home")
      end
    end
  end
end
