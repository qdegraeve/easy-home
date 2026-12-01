import { Controller } from "@hotwired/stimulus"

// The search of the history (HistoryController): filters the lines in place as one types, accents and case aside,
// on the words each line carries (data-search-text, written by HistoryHelper#history_search_text). Without a query,
// the waterings are one line; with one, the plant's own watering shows instead.
export default class extends Controller {
  static targets = ["input", "row", "summary", "empty", "caption"]

  filter() {
    const query = normalize(this.inputTarget.value)
    let shown = 0

    this.rowTargets.forEach((row) => {
      const visible = query
        ? row.dataset.searchText.includes(query)
        : !row.hasAttribute("data-search-only")
      row.hidden = !visible
      if (visible) shown += 1
    })
    this.summaryTargets.forEach((summary) => { summary.hidden = query !== "" })
    this.emptyTarget.classList.toggle("hidden", !query || shown > 0)
    this.captionTarget.textContent = query ? this.results(shown) : this.captionTarget.dataset.default
  }

  results(count) {
    // French: 0 and 1 are singular.
    const text = count <= 1 ? this.captionTarget.dataset.resultsOne : this.captionTarget.dataset.resultsOther
    return text.replace("%{count}", count)
  }
}

// "Pétunia  d’eau" → "petunia d’eau": the same as HistoryHelper.searchable on the server.
export function normalize(text) {
  return text.normalize("NFD").replace(/\p{Mn}/gu, "").toLowerCase().trim().replace(/\s+/g, " ")
}