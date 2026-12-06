// The key of an article name, to know that two names are the same article: without case, accents nor extra spaces
// ("Œufs " is "oeufs"). The same rules as Shopping::NameKey in Ruby, checked on the same examples
// (spec/fixtures/files/shopping_name_keys.json).
const LIGATURES = { "œ": "oe", "æ": "ae", "ß": "ss" }

export function nameKey(name) {
  return name
    .normalize("NFD")
    .replace(/\p{Mn}/gu, "")
    .toLowerCase()
    .replace(/[œæß]/g, (letter) => LIGATURES[letter])
    .replace(/\s+/g, " ")
    .trim()
}
