# The e-mails dressed as the posters (ADR 0027): a band of ink with the title, the text on paper, one button. Inline
# styles and tables only, which every mail client reads; the colors are those of the inks (application.tailwind.css).
module MailerHelper
  INKS = {
    green: { background: "#35c781", text: "#141f6b" },
    pink: { background: "#ff7cc4", text: "#141f6b" }
  }.freeze
  NAVY = "#16247a".freeze
  PAPER = "#fff8e8".freeze
  FONT = "'Bricolage Grotesque', 'Helvetica Neue', Helvetica, Arial, sans-serif".freeze

  def mail_ink
    INKS.fetch(content_for(:mail_ink).to_sym)
  end

  # The one thing to do, as the buttons of the site: navy, round, bold.
  def mail_button(label, url)
    style = "display: inline-block; padding: 14px 26px; border-radius: 999px; background: #{NAVY}; color: #{PAPER}; " \
            "font-family: #{FONT}; font-size: 17px; font-weight: 800; text-decoration: none;"
    link_to(label, url, style:)
  end
end
