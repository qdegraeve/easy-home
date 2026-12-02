import { Controller } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"

// A select whose options are pages: choosing one goes there in place ("Pour" of a new task: the form for the house,
// an equipment or a plant). Replace: no screen stacked in the Android app, no step in the browser history.
//
//   <select data-controller="navigate-select" data-action="navigate-select#visit">
//     <option value="/tasks/new">La maison</option>
//   </select>
export default class extends Controller {
  visit() {
    Turbo.visit(this.element.value, { action: "replace" })
  }
}