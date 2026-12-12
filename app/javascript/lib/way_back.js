// Where the way back of a page leads in a browser. The link names a fixed page (the list of the sheet), but the user
// may come from elsewhere (Aujourd'hui, the agenda): when Turbo knows the page behind this one in the history, going
// back there is what the user expects, as the back gesture does in the Android app. Never towards a form already sent
// (new, edit), nor out of the app: then the link stays a link.
const FORM = /\/(new|edit)$/

let shown = null
let behind = null

export function startWayBack(target = document) {
  target.addEventListener("turbo:visit", ({ detail: { action } }) => {
    // A replace (a tab) keeps the page behind; a restore (back, forward) leaves it unknown.
    if (action === "advance") behind = shown
    if (action === "restore") behind = null
  })
  target.addEventListener("turbo:load", () => { shown = window.location.href })
}

export function canGoBack() {
  return behind !== null && !FORM.test(new URL(behind).pathname)
}
