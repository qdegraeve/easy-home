module Drawings
  # The drawing of a text written by someone (the title of a task): the first line below that knows one of its
  # words, whatever its accents.
  # Adding a drawing: its file in app/assets/images/drawings, and its words here.
  module Dictionary
    WORDS = {
      bin: /poubelle|\btri\b|\b(le|du) verre\b/,
      pool: /piscine|chlore/,
      cat: /\bchats?\b|croquette/,
      monstera: /arros|brumis|plante|rempot|\btailler|engrais/,
      cart: /\bcourses?\b|acheter|\bachats?\b/,
      wrench: /filtre|\brepar|vidang|\bcontroler?\b/,
      pot: /recette|cuisin|\bdiner\b/,
      laundry: /linge|lessive/
    }.freeze

    def self.find(text)
      plain = I18n.transliterate(text).downcase
      WORDS.find { |_, pattern| pattern.match?(plain) }&.first
    end
  end
end
