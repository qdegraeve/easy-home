import { Controller } from "@hotwired/stimulus"
import { normalize } from "../lib/normalize_text"

// The search of the addresses (contacts/index.html.erb): filters the rows in place as one types, accents and case aside,
// on the words each row carries (data-search-text, written by ContactsHelper#contact_search_text). A group whose rows
// are all hidden goes with its heading; nothing found shows a message. Run again when the page is morphed (it comes
// back from the server with every row shown, the field keeps what was typed).
export default class extends Controller {
  static targets = ["input", "row", "group", "empty"]

  filter() {
    const query = normalize(this.inputTarget.value)
    const shownRows = this.rowTargets.filter((row) => {
      const visible = row.dataset.searchText.includes(query)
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
