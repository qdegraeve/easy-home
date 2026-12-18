import { Controller } from "@hotwired/stimulus"

// "Retrouver l'adresse" (ADR 0030): searches a place by its name through the server (Google Places), then fills the
// address form with the chosen one. Every call of a search carries the same session token, renewed after a choice:
// Google then bills only the details of the place chosen. Nothing is saved here.
export default class extends Controller {
  static targets = ["input", "results", "status", "name", "phone", "address", "link", "category", "household"]
  static values = {
    url: String,
    session: String,
    error: String,
    delay: { type: Number, default: 400 },
    minLength: { type: Number, default: 3 },
  }

  disconnect() {
    clearTimeout(this.timeout)
    this.abortController?.abort()
  }

  search() {
    this.#cancelPending()

    const query = this.inputTarget.value.trim()
    if (query.length < this.minLengthValue) {
      this.#clearResults()
      return
    }

    this.timeout = setTimeout(() => this.#fetchSuggestions(query), this.delayValue)
  }

  // Enter in the field: searches right away instead of submitting the form.
  searchNow() {
    this.#cancelPending()

    const query = this.inputTarget.value.trim()
    if (query.length >= this.minLengthValue) this.#fetchSuggestions(query)
  }

  async choose({ params: { id } }) {
    this.#cancelPending()
    this.#clearResults()
    this.statusTarget.textContent = ""
    this.abortController = new AbortController()
    const url = this.#url(`${this.urlValue}/${encodeURIComponent(id)}`)

    try {
      const response = await fetch(url, {
        headers: { Accept: "application/json" },
        signal: this.abortController.signal,
      })
      if (!response.ok) return this.#showError()

      this.#fill(await response.json())
      // The session ended with the details: the next search is a new one.
      this.sessionValue = ""
      this.inputTarget.value = ""
    } catch (error) {
      if (error.name !== "AbortError") this.#showError()
    }
  }

  async #fetchSuggestions(query) {
    this.abortController = new AbortController()
    const url = this.#url(this.urlValue)
    url.searchParams.set("q", query)

    try {
      const response = await fetch(url, {
        headers: { Accept: "text/html" },
        signal: this.abortController.signal,
      })
      if (!response.ok) return this.#showError()

      this.resultsTarget.innerHTML = await response.text()
      // Said to screen readers: how many places came, or none.
      this.statusTarget.textContent = this.resultsTarget.firstElementChild?.dataset.status ?? ""
      this.inputTarget.setAttribute("aria-expanded", String(this.resultsTarget.querySelector("[role=option]") !== null))
    } catch (error) {
      if (error.name !== "AbortError") this.#showError()
    }
  }

  #url(path) {
    // One token per opening of the form, born with the first search.
    if (!this.sessionValue) this.sessionValue = crypto.randomUUID()

    const url = new URL(path, window.location.origin)
    // The household the address is for, when the form offers a choice (the quota is counted for it).
    if (this.hasHouseholdTarget) url.searchParams.set("household_id", this.householdTarget.value)
    url.searchParams.set("session", this.sessionValue)
    return url
  }

  #fill(place) {
    this.nameTarget.value = place.name
    this.phoneTarget.value = place.phone
    this.addressTarget.value = place.address
    this.linkTarget.value = place.url
    this.categoryTargets.forEach((radio) => {
      radio.checked = radio.value === place.category
    })
  }

  #cancelPending() {
    clearTimeout(this.timeout)
    this.abortController?.abort()
  }

  #clearResults() {
    this.resultsTarget.innerHTML = ""
    this.inputTarget.setAttribute("aria-expanded", "false")
  }

  // The form stays usable by hand.
  #showError() {
    this.#clearResults()
    this.statusTarget.textContent = this.errorValue
  }
}
