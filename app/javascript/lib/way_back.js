// Where the way back of a page leads in a browser. The link names a fixed page (the list of the sheet), but the user
// may come from elsewhere (Aujourd'hui, the agenda): when Turbo knows the page behind this one in the history, going
// back there is what the user expects, as the back gesture does in the Android app. Never towards a form (new, edit)
// nor a page left by sending a form (its result follows it in the history), nor out of the app: then the link stays a
// link.
const FORM = /\/(new|edit)$/

let shown = null
let behind = null
let sent = false

export function startWayBack(target = document) {
  // A form of the page, not of a frame (the dialog), whose answer leads to another page.
  target.addEventListener("turbo:submit-end", ({ target: form, detail: { success } }) => {
    sent = success && !form.closest("turbo-frame")
  })
  target.addEventListener("turbo:visit", ({ detail: { url, action } }) => {
    // A replace (a tab), or a visit of the page shown (Turbo replaces it), keeps the page behind; a restore (back,
    // forward) leaves it unknown.
    if (sent || action === "restore") behind = null
    else if (action === "advance" && url !== shown) behind = shown
    sent = false
  })
  target.addEventListener("turbo:load", () => { shown = window.location.href })
}

export function canGoBack() {
  return behind !== null && !FORM.test(new URL(behind).pathname)
}
