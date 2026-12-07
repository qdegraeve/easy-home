module Shopping
  # The key of an article name, to know that two names are the same article: without case, accents nor extra spaces
  # ("Œufs " = "oeufs"), and singular or plural alike ("avocats" = "avocat", "choux-fleurs" = "chou-fleur").
  # The plural rule is plain French spelling, without a dictionary: a word of more than 3 letters loses a final "s"
  # (not "ss"), or the "x" of "aux", "eux", "oux". Applied to both forms, it only has to be the same for both: "ananas"
  # is "anana" either way. Another language needs its own rule (docs/conception/liste-de-courses.md, "Langue"). The
  # same rules exist in JavaScript for the autocomplete (shared examples: spec/fixtures/files/shopping_name_keys.json).
  module NameKey
    LIGATURES = { "œ" => "oe", "æ" => "ae", "ß" => "ss" }.freeze

    def self.call(name)
      text = name.to_s.unicode_normalize(:nfd).gsub(/\p{Mn}/, "").downcase.gsub(/[œæß]/, LIGATURES).squish
      text.split(" ").map { |word| word.split("-").map { |part| singular(part) }.join("-") }.join(" ")
    end

    def self.singular(word)
      return word if word.length <= 3
      return word.delete_suffix("x") if word.end_with?("aux", "eux", "oux")
      return word.delete_suffix("s") if word.end_with?("s") && !word.end_with?("ss")

      word
    end
  end
end
