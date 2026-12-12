import { Controller } from "@hotwired/stimulus"

const COOKIE_MAX_AGE = 20 * 365 * 24 * 60 * 60 // as cookies.permanent

// Day, night or the choice of the phone (settings/show.html.erb): applied at once on <html>, and kept on this phone in
// the cookie the server reads (ApplicationHelper#theme).
export default class extends Controller {
  static targets = ["choice"]

  // A page taken from the cache of Turbo may show a former choice: <html> is the truth.
  connect() {
    const theme = document.documentElement.dataset.theme
    this.choiceTargets.forEach((choice) => { choice.checked = choice.value === theme })
  }

  choose({ target }) {
    document.documentElement.dataset.theme = target.value

    const secure = window.location.protocol === "https:" ? "; secure" : ""
    document.cookie = `theme=${target.value}; path=/; max-age=${COOKIE_MAX_AGE}; samesite=lax${secure}`
  }
}