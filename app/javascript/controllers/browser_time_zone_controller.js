import { Controller } from "@hotwired/stimulus"

// Fills a hidden field with the time zone of the browser ("Europe/Paris"): a new household starts in the time zone
// of the person who creates it (ADR 0033). Left as is when the browser gives none.
export default class extends Controller {
  connect() {
    const timeZone = Intl.DateTimeFormat().resolvedOptions().timeZone
    if (timeZone) this.element.value = timeZone
  }
}