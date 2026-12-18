// The sheet of a task, a plant or an equipment makes its household the active one when it is visited (ADR 0033). A
// prefetched page (a link hovered) changes nothing on the server, and Turbo would show it on the click that follows:
// the sheet of another household under the old one, without its message. These sheets are never prefetched.
const SHEET = /^\/(tasks|plants|equipment)\/\d+\/?$/

export function switchesHousehold(url) {
  return SHEET.test(new URL(url, window.location.origin).pathname)
}

export function startSheetPrefetchGuard() {
  document.addEventListener("turbo:before-prefetch", (event) => {
    if (switchesHousehold(event.target.href)) event.preventDefault()
  })
}
