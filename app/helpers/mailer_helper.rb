# The e-mails framed as the wall of the app (ADR 0027, layouts/mailer): tiles of ink with their drawings above and
# below, the text on a white card, one button. Inline styles, tables and bgcolor, which every mail client reads,
# Outlook included; the colors are those of the inks (application.tailwind.css). The drawings are PNG (most mail
# clients show no SVG), made from app/assets/images/drawings with their colors set:
# `rsvg-convert -w 192 -h 192 drawing.svg -o app/assets/images/mail/drawing.png`.
module MailerHelper
  INKS = {
    yellow: "#ffe100",
    green: "#35c781",
    blue: "#1d3bd1",
    pink: "#ff7cc4",
    lilac: "#c9bdf0",
    sky: "#8fd0ef",
    cream: "#f7f1e3"
  }.freeze
  NAVY = "#16247a".freeze
  PAPER = "#fff8e8".freeze
  CREAM = "#fff3d1".freeze
  FONT = "'Bricolage Grotesque', 'Helvetica Neue', Helvetica, Arial, sans-serif".freeze

  # The title every e-mail sets, in its white card: content_for(:mail_title, …).
  def mail_title
    title = content_for(:mail_title)
    raise ArgumentError, "An e-mail sets its title: content_for(:mail_title, …)" if title.blank?

    title
  end

  # A tile of the wall: its ink, its drawing in the bottom right corner.
  def mail_tile(ink, drawing, size, width:, height:, rowspan: 1)
    color = INKS.fetch(ink)
    tag.td(
      mail_drawing(drawing, size),
      rowspan:,
      width:,
      height:,
      bgcolor: color,
      align: "right",
      valign: "bottom",
      style: "padding: 10px; background-color: #{color};"
    )
  end

  # Drawn at twice its size for sharp screens; shrinks with a narrow tile on a phone.
  def mail_drawing(name, size)
    image_tag(
      "mail/#{name}.png",
      alt: t("layouts.mailer.drawings.#{name}"),
      width: size,
      height: size,
      "aria-hidden": "true",
      style: "display: block; border: 0; max-width: 100%; height: auto;"
    )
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
