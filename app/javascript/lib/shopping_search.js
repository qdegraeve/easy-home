// The search of the autocomplete of the shopping list, in the phone (shopping_autocomplete_controller.js).

// A quantity typed before the name, kept with the article chosen: "3 lai", "500g de ri", "1 l d'ea". The units are
// those of Shopping::Entry in Ruby (app/domain/shopping/entry.rb).
const UNITS = [
  "kg", "g", "mg", "l", "cl", "dl", "ml", "kilo", "kilos", "gramme", "grammes", "litre", "litres",
  "boîte", "boîtes", "boite", "boites", "paquet", "paquets", "pack", "packs", "bouteille", "bouteilles",
  "sachet", "sachets", "pot", "pots", "tranche", "tranches", "botte", "bottes", "barquette", "barquettes",
  "douzaine", "douzaines", "rouleau", "rouleaux", "pièce", "pièces"
].sort((a, b) => b.length - a.length)
const AMOUNT = new RegExp(
  `^(\\d{1,4}(?:[.,]\\d{1,2})?)\\s*(${UNITS.join("|")})(?=\\s)\\s*(?:de\\s+|d['’]\\s*)?(.*)$`, "isu"
)
const COUNT = /^(\d{1,3})\s+(.*)$/su

export function splitQuantity(text) {
  const amount = text.match(AMOUNT)
  if (amount) return { quantity: `${amount[1]} ${amount[2]}`, text: amount[3] }

  const count = text.match(COUNT)
  return count ? { quantity: count[1], text: count[2] } : { quantity: null, text }
}

// 0: the key starts with the query, or one of its words does ("creme fr", "lard"). 1: close, a letter off in a whole
// word of 4 letters or more ("yahourt" for "yaourt", "tomtes" for "tomates"), or in the start of a word from 5 letters
// typed ("yahou" for "yaourt"): "pain" never proposes "Paille". null: no match.
export function closeness(key, query) {
  if (key.startsWith(query) || key.includes(` ${query}`)) return 0

  const words = key.split(" ")
  const close = query.split(" ").every((part) => words.some((word) => wordMatches(word, part)))
  return close ? 1 : null
}

function wordMatches(word, part) {
  if (word.startsWith(part)) return true
  if (part.length < 4) return false
  if (distance(word, part) <= 1) return true
  if (part.length < 5) return false

  return [part.length - 1, part.length, part.length + 1].some((length) => {
    return distance(word.slice(0, length), part) <= 1
  })
}

// The edits between two words (a letter added, removed, changed, or two swapped), 2 meaning "2 or more".
function distance(a, b) {
  if (Math.abs(a.length - b.length) > 1) return 2

  const rows = [...Array(a.length + 1)].map((_, i) => [i, ...Array(b.length).fill(0)])
  for (let j = 1; j <= b.length; j++) rows[0][j] = j
  for (let i = 1; i <= a.length; i++) {
    for (let j = 1; j <= b.length; j++) {
      const cost = a[i - 1] === b[j - 1] ? 0 : 1
      rows[i][j] = Math.min(rows[i - 1][j] + 1, rows[i][j - 1] + 1, rows[i - 1][j - 1] + cost)
      if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) {
        rows[i][j] = Math.min(rows[i][j], rows[i - 2][j - 2] + 1)
      }
    }
  }
  return rows[a.length][b.length]
}
