import { Controller } from "@hotwired/stimulus"
import { normalize } from "../lib/normalize_text"

// The search of the addresses (contacts/index.html.erb): filters the rows in place as one types, accents and case aside,
// on the words each row carries (data-search-text, written by ContactsHelper#contact_search_text). With several address
// books, a "Foyer" select keeps the rows of one household (data-household of a row; absent with one address book). A
// group whose rows are all hidden goes with its heading; nothing found shows a message. Run again when the page is
// morphed (it comes back from the server with every row shown, the field keeps what was typed, the select goes back to
// the server's value: the choice made is put back).
export default class extends Controller {
  static targets = ["input", "row", "group", "empty", "household"]

  householdKey = ""

  filter(event) {
    // No more choice (a single address book left after a morph): no more filter either.
    if (!this.hasHouseholdTarget) this.householdKey = ""
    if (this.hasHouseholdTarget) {
      if (event?.target === this.householdTarget) this.householdKey = this.householdTarget.value
      this.householdTarget.value = this.householdKey
      // The option may be gone after a morph (the select then fell back to another value): follow what it shows.
      this.householdKey = this.householdTarget.value
    }

    const query = normalize(this.inputTarget.value)
    const shownRows = this.rowTargets.filter((row) => {
      const visible = row.dataset.searchText.includes(query) &&
        (this.householdKey === "" || row.dataset.household === this.householdKey)
      // The row is inside the <li> of its group, which carries the separating lines.
      row.closest("li").hidden = !visible
      return visible
    })

    this.groupTargets.forEach((group) => {
      group.hidden = !shownRows.some((row) => group.contains(row))
    })
    this.emptyTarget.hidden = shownRows.length > 0
  }
}
