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

        expect(Nokogiri::HTML(mail.html_part.body.to_s).at_css("h1").text).to be_present
        expect(mail.text_part.body.to_s).to be_present
      end
    end
  end
end
