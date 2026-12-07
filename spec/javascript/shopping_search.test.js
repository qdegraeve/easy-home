import { describe, expect, it } from "vitest"
import { closeness, splitQuantity } from "../../app/javascript/lib/shopping_search"
import { nameKey } from "../../app/javascript/lib/shopping_name_key"

// The units come with the page (Shopping::Entry::UNITS); a few of them here.
const UNITS = ["g", "kg", "l", "paquet", "paquets", "pot", "pots"]

describe("the quantity typed before the name, in the autocomplete", () => {
  it("is a count, or an amount with its unit, attached or not, with or without de", () => {
    expect(splitQuantity("3 lai", UNITS)).toEqual({ quantity: "3", text: "lai" })
    expect(splitQuantity("500g de ri", UNITS)).toEqual({ quantity: "500 g", text: "ri" })
    expect(splitQuantity("1 l d'ea", UNITS)).toEqual({ quantity: "1 l", text: "ea" })
    expect(splitQuantity("2 paquets de pâ", UNITS)).toEqual({ quantity: "2 paquets", text: "pâ" })
  })

  it("is none for a name that only starts like one", () => {
    expect(splitQuantity("3 lardo", UNITS)).toEqual({ quantity: "3", text: "lardo" })
    expect(splitQuantity("7up", UNITS)).toEqual({ quantity: null, text: "7up" })
    expect(splitQuantity("lait", UNITS)).toEqual({ quantity: null, text: "lait" })
  })
})

describe("how close an article is to what is typed", () => {
  const close = (name, typed) => closeness(nameKey(name), nameKey(typed))

  it("matches the start of a word, several words, singular or plural alike", () => {
    expect(close("Pommes de terre", "pomme")).toBe(0)
    expect(close("Pommes de terre", "terres")).toBe(0)
    expect(close("Crème fraîche", "creme fr")).toBe(0)
    expect(close("Avocat", "avocats")).toBe(0)
  })

  it("comes next with a letter off in a word of 4 letters or more", () => {
    expect(close("Yaourt nature", "yahourt")).toBe(1)
    expect(close("Tomates", "tomtes")).toBe(1)
    expect(close("Courgettes", "courgetes")).toBe(1)
    expect(close("Biscottes", "bsicottes")).toBe(1)
  })

  it("compares a short word whole, the start of a word only from 5 letters typed", () => {
    expect(close("Yaourt", "yahou")).toBe(1)
    expect(close("Paille", "pain")).toBeNull()
    expect(close("Laine de verre", "lait")).toBeNull()
    expect(close("Tomates", "tomb")).toBeNull()
  })

  it("does not match a short word with a letter off, nor two letters off", () => {
    expect(close("Pain", "bai")).toBeNull()
    expect(close("Yaourt", "yahurtt")).toBeNull()
    expect(close("Lait", "riz")).toBeNull()
  })
})
