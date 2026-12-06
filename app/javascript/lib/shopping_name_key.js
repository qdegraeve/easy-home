// The key of an article name, to know that two names are the same article: without case, accents nor extra spaces
// ("Œufs " is "oeufs"), singular or plural alike ("avocats" is "avocat", "choux-fleurs" is "chou-fleur"). The same as
// Shopping::NameKey in Ruby, checked on the same examples (spec/fixtures/files/shopping_name_keys.json).
const LIGATURES = { "œ": "oe", "æ": "ae", "ß": "ss" }

function singular(word) {
  if (word.length <= 3) return word
  if (/(aux|eux|oux)$/.test(word)) return word.slice(0, -1)
  if (word.endsWith("s") && !word.endsWith("ss")) return word.slice(0, -1)
  return word
}

export function nameKey(name) {
  return name
    .normalize("NFD")
    .replace(/\p{Mn}/gu, "")
    .toLowerCase()
    .replace(/[œæß]/g, (letter) => LIGATURES[letter])
    .replace(/\s+/g, " ")
    .trim()
    .split(" ")
    .map((word) => word.split("-").map(singular).join("-"))
    .join(" ")
}
