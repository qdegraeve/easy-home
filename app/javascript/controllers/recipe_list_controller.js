import { Controller } from "@hotwired/stimulus"
import { normalize } from "../lib/normalize_text"

const QUICK_MINUTES = 30

// What each sort puts first, from the data attributes of a card (recipes/_recipe.html.erb). Ties fall back on the
// name, then on the position the server sent them in (data-position: the order of the DOM changes with each sort).
const SORTS = {
  // The best average opinion; a recipe without any opinion last.
  favorites: (a, b) => b.average - a.average,
  // Cooked the longest ago; never cooked first (an empty date sorts before any ISO date).
  oldest: (a, b) => (a.lastCooked < b.lastCooked ? -1 : a.lastCooked > b.lastCooked ? 1 : 0),
  quickest: (a, b) => a.minutes - b.minutes,
  alphabetical: () => 0,
}

// The list of recipes (recipes/index.html.erb): searches (name and ingredients, accents and case aside), filters and
// sorts the cards in the page, as one types or taps: a household has a few dozen recipes, not thousands. With several
// kitchens, a "Foyer" select keeps the recipes of one household (data-household of a card; absent with one kitchen).
// Run again when the page is morphed (it comes back from the server in its own order, the search field keeps what was
// typed).
export default class extends Controller {
  static targets = ["input", "grid", "card", "count", "empty", "courseChip", "flagChip", "sort", "household"]
  static values = { filtered: String }

  connect() {
    this.course = ""
    this.flags = new Set()
    this.sortKey = this.sortTarget.value
    this.householdKey = ""
    this.apply()
  }

  chooseCourse({ params: { course } }) {
    this.course = course
    this.apply()
  }

  toggle({ params: { flag } }) {
    if (this.flags.has(flag)) this.flags.delete(flag)
    else this.flags.add(flag)
    this.apply()
  }

  // "Tout afficher": no search, no filter (the household included); the sort stays.
  reset() {
    this.inputTarget.value = ""
    this.course = ""
    this.householdKey = ""
    this.flags.clear()
    this.apply()
  }

  apply(event) {
    // A change of the select is the new sort; after a morph the select may be back on the server's value.
    if (event?.target === this.sortTarget) this.sortKey = this.sortTarget.value
    this.sortTarget.value = this.sortKey
    // No more choice (a single kitchen left after a morph): no more filter either.
    if (!this.hasHouseholdTarget) this.householdKey = ""
    if (this.hasHouseholdTarget) {
      if (event?.target === this.householdTarget) this.householdKey = this.householdTarget.value
      this.householdTarget.value = this.householdKey
    }

    const query = normalize(this.inputTarget.value)
    const cards = this.cardTargets.map((element) => this.read(element))
    const shown = cards.filter((card) => this.matches(card, query))

    cards.forEach((card) => { card.element.hidden = !shown.includes(card) })
    this.gridTarget.append(...cards.sort((a, b) => this.compare(a, b)).map((card) => card.element))
    this.showChips()
    this.showCount(
      shown.length,
      Boolean(query) || this.course !== "" || this.householdKey !== "" || this.flags.size > 0
    )
    this.emptyTarget.hidden = shown.length > 0
  }

  read(element) {
    const data = element.dataset
    return {
      element,
      searchText: data.searchText,
      name: data.name,
      course: data.course,
      minutes: Number(data.minutes),
      easy: data.easy === "true",
      vegetarian: data.vegetarian === "true",
      // No opinion yet: the server leaves the attribute out, and the recipe goes last.
      average: data.average ? Number(data.average) : -1,
      lastCooked: data.lastCooked || "",
      position: Number(data.position),
      household: data.household || "",
    }
  }

  matches(card, query) {
    return card.searchText.includes(query) &&
      (this.householdKey === "" || card.household === this.householdKey) &&
      (this.course === "" || card.course === this.course) &&
      (!this.flags.has("quick") || card.minutes <= QUICK_MINUTES) &&
      (!this.flags.has("easy") || card.easy) &&
      (!this.flags.has("vegetarian") || card.vegetarian)
  }

  compare(a, b) {
    return SORTS[this.sortKey](a, b) || a.name.localeCompare(b.name) || a.position - b.position
  }

  showChips() {
    this.courseChipTargets.forEach((chip) => {
      chip.setAttribute("aria-pressed", String(chip.dataset.recipeListCourseParam === this.course))
    })
    this.flagChipTargets.forEach((chip) => {
      chip.setAttribute("aria-pressed", String(this.flags.has(chip.dataset.recipeListFlagParam)))
    })
  }

  // "7" or, once something is asked, "7 sur 12".
  showCount(shown, filtered) {
    const total = this.countTarget.dataset.total
    this.countTarget.textContent = filtered
      ? this.filteredValue.replace("%{shown}", shown).replace("%{total}", total)
      : String(total)
  }
}
