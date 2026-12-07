// The checks of the shopping list not sent yet (no network in the shop), kept on the phone until they reach the
// server (background_submit_controller.js): the URL of the check of an article, and its method ("post" checks,
// "delete" unchecks). The last gesture on an article replaces the one before: checked then unchecked, only the
// uncheck goes. Both are harmless twice on the server. Kept in the localStorage: a page reloaded, or the app opened
// again, sends them when the network is back. One key per user: another one signed in on the phone never sends
// them. Read again before each change: a page left meanwhile may have sent some.
export default class WaitingChecks {
  constructor(key, storage = window.localStorage) {
    this.key = key
    this.storage = storage
    this.stored = true
    this.checks = new Map()
    this.#read()
  }

  get size() {
    this.#read()
    return this.checks.size
  }

  entries() {
    this.#read()
    return [...this.checks]
  }

  keep(url, method) {
    this.#read()
    this.checks.set(url, method)
    this.#write()
  }

  // Sent (or refused): forgotten, unless a newer gesture on the article came meanwhile.
  forget(url, method) {
    this.#read()
    if (this.checks.get(url) !== method) return

    this.checks.delete(url)
    this.#write()
  }

  #read() {
    if (!this.stored) return

    let stored
    try {
      stored = this.storage.getItem(this.key)
    } catch {
      this.stored = false
      return
    }
    try {
      const checks = JSON.parse(stored)
      this.checks = new Map(Array.isArray(checks) ? checks : [])
    } catch {
      this.checks = new Map()
    }
  }

  // A storage refused (private browsing, full) keeps them for the page only, from then on.
  #write() {
    try {
      if (this.checks.size === 0) this.storage.removeItem(this.key)
      else this.storage.setItem(this.key, JSON.stringify([...this.checks]))
    } catch {
      this.stored = false
    }
  }
}
