# The e-mails dressed as the posters (ADR 0027): a band of ink with the title, the text on paper, one button. Inline
# styles, tables and bgcolor, which every mail client reads, Outlook included; the colors are those of the inks
# (application.tailwind.css).
module MailerHelper
  INKS = {
    green: { background: "#35c781", text: "#141f6b" },
    pink: { background: "#ff7cc4", text: "#141f6b" }
  }.freeze
  NAVY = "#16247a".freeze
  PAPER = "#fff8e8".freeze
  FONT = "'Bricolage Grotesque', 'Helvetica Neue', Helvetica, Arial, sans-serif".freeze

  # The ink of the band, which every e-mail chooses: content_for(:mail_ink, "green").
  def mail_ink
    name = content_for(:mail_ink)
    raise ArgumentError, "An e-mail sets its ink: content_for(:mail_ink, #{INKS.keys.join(' or ')})" if name.blank?

    INKS.fetch(name.to_sym)
  end

  # The one thing to do, as the buttons of the site: navy, round, bold. The cell carries the color, the link the
  # padding: Outlook ignores both on a link alone.
  def mail_button(label, url)
    link = link_to(
      label,
      url,
      style: "display: block; padding: 14px 26px; color: #{PAPER}; font-family: #{FONT}; font-size: 17px; " \
             "font-weight: 800; text-decoration: none; overflow-wrap: anywhere;"
    )
    cell = tag.td(link, bgcolor: NAVY, style: "background-color: #{NAVY}; border-radius: 999px;")
    tag.table(tag.tr(cell), role: "presentation", cellpadding: 0, cellspacing: 0, border: 0)
  end
end
