module RecipeImport
  # What a site wrote in a field, as plain text: tags removed (scripts and styles with their content), entities
  # decoded, line breaks kept where the markup had them, invisible and direction-changing characters dropped. The
  # result is only ever displayed escaped; it never is markup.
  module PlainText
    # What is read of a field: a page cannot make the server chew through a huge string.
    INPUT_LIMIT = 50_000
    LINE_BREAKS = %r{<\s*(?:br|/p|/li|/div|/h[1-6]|/tr)\b[^>]*>}i
    INVISIBLE = /[​-‏‪-‮⁠-⁩﻿­]/

    # Several lines, separated by "\n".
    def self.text(value)
      return "" unless value.is_a?(String)

      # A field that was escaped twice ("&lt;p&gt;Mix&lt;/p&gt;") shows its tags once decoded: stripped a second time.
      first = strip_markup(value.first(INPUT_LIMIT))
      lines(first.include?("<") ? strip_markup(first) : first)
    end

    # One line: the line breaks become spaces.
    def self.line(value)
      text(value).tr("\n", " ").squeeze(" ").strip
    end

    # Nokogiri refuses a tree nested too deep: such a field is no text, it reads as empty.
    def self.strip_markup(html)
      fragment = Nokogiri::HTML5.fragment(html.gsub(LINE_BREAKS) { |tag| "#{tag}\n" })
      fragment.css("script, style, template").remove
      fragment.text
    rescue ArgumentError
      ""
    end

    def self.lines(text)
      cleaned = text.gsub(INVISIBLE, "").gsub(/[[:space:]&&[^\n]]+/, " ").gsub(/[[:cntrl:]&&[^\n]]/, "")
      cleaned.lines.map(&:strip).compact_blank.join("\n")
    end

    private_class_method :strip_markup, :lines
  end
end
