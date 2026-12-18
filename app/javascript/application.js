// Entry point for the build script in your package.json
import { Turbo } from "@hotwired/turbo-rails"
import "./controllers"
import { startPageTransitions } from "./lib/page_transitions"
import { startWayBack } from "./lib/way_back"
import { startSheetPrefetchGuard } from "./lib/sheet_prefetch"
import { confirmWithDialog, confirmOptions } from "./lib/confirm_dialog"

Turbo.config.forms.confirm = (message, form) => confirmWithDialog(message, confirmOptions(form))

startPageTransitions()
startWayBack()
startSheetPrefetchGuard()

// A morph refresh (home page after a completion, plant page) would fold the <details> the user opened (archived
// plants): their state is the user's, not the server's.
document.addEventListener("turbo:before-morph-attribute", (event) => {
  if (event.target.tagName === "DETAILS" && event.detail.attributeName === "open") event.preventDefault()
})

// Nor close the dialog open over the page, or stop it going down (its frame, refresh="morph", reloads what it shows).
document.addEventListener("turbo:before-morph-attribute", (event) => {
  const kept = ["open", "class"].includes(event.detail.attributeName)
  if (event.target.id === "modal-dialog" && kept) event.preventDefault()
})

// A refresh (shopping list after an article sent in the background, a page updated by another member) must not wipe
// what is being typed in the field that has the focus.
document.addEventListener("turbo:before-morph-attribute", (event) => {
  if (event.target === document.activeElement && event.detail.attributeName === "value") event.preventDefault()
})
