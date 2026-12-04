module Shopping
  # The key of an article name, to know that two names are the same article: without case, accents nor extra spaces
  # ("Œufs " = "oeufs"). The same rules exist in JavaScript for the autocomplete (shared examples:
  # spec/fixtures/files/shopping_name_keys.json).
  module NameKey
    LIGATURES = { "œ" => "oe", "æ" => "ae", "ß" => "ss" }.freeze

    def self.call(name)
      name.to_s.unicode_normalize(:nfd).gsub(/\p{Mn}/, "").downcase
        .gsub(/[œæß]/, LIGATURES).squish
    end
  end
end
