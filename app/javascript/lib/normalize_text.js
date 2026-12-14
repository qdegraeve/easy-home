// "Pétunia  d’eau" → "petunia d’eau": accents and case aside, spaces squeezed. The same as HistoryHelper.searchable on
// the server, so that what is typed finds what is written (data-search-text).
export function normalize(text) {
  return text.normalize("NFD").replace(/\p{Mn}/gu, "").toLowerCase().trim().replace(/\s+/g, " ")
}
