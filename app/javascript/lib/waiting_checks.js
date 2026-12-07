// The checks of the shopping list not sent yet (no network in the shop), kept on the phone until they reach the
// server (background_submit_controller.js): the URL of the check of an article, and its method ("post" checks,
// "delete" unchecks). The last gesture on an article replaces the one before: checked then unchecked, only the
// uncheck goes. Both are harmless twice on the server. Kept in the localStorage: a page reloaded, or the app opened
// again, sends them when the network is back.
const KEY = "shopping-waiting-checks"

export default class WaitingChecks {
  constructor(storage = window.localStorage) {
    this.storage = storage
    this.checks = new Map(this.#read())
  }

  get size() {
    return this.checks.size
  }

  entries() {
    return [...this.checks]
  }

  keep(url, method) {
    this.checks.set(url, method)
    this.#write()
  }

  // Sent (or refused): forgotten, unless a newer gesture on the article came meanwhile.
  forget(url, method) {
    if (this.checks.get(url) !== method) return

    this.checks.delete(url)
    this.#write()
  }

  #read() {
    try {
      const checks = JSON.parse(this.storage.getItem(KEY))
      return Array.isArray(checks) ? checks : []
    } catch {
      return []
    }
  }

  // A storage refused (private browsing, full) keeps them for the page only.
  #write() {
    try {
      if (this.checks.size === 0) this.storage.removeItem(KEY)
      else this.storage.setItem(KEY, JSON.stringify(this.entries()))
    } catch {
      // The page still has them.
    }
  }
}
