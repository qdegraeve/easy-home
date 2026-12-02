import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import SecretController from "../../app/javascript/controllers/secret_controller"

describe("a value of the practical information", () => {
  let application

  beforeEach(async () => {
    document.body.innerHTML = `
      <div data-controller="secret" data-secret-copied-value="Copié">
        <span data-secret-target="mask">••••••</span>
        <span class="hidden" data-secret-target="value"> 4821 </span>
        <button data-action="secret#toggle" data-secret-target="toggle" aria-expanded="false"
                data-show-label="Afficher" data-hide-label="Masquer">Afficher</button>
        <button data-action="secret#copy" data-secret-target="copy">Copier</button>
        <span role="status" data-secret-target="status"></span>
      </div>`
    application = Application.start()
    application.register("secret", SecretController)
    await Promise.resolve()
  })

  afterEach(() => {
    application.stop()
    vi.useRealTimers()
  })

  const target = (name) => document.querySelector(`[data-secret-target=${name}]`)

  it("shows a sensitive value in place of its mask, then masks it again", () => {
    target("toggle").click()
    expect(target("value").classList.contains("hidden")).toBe(false)
    expect(target("mask").classList.contains("hidden")).toBe(true)
    expect(target("toggle").getAttribute("aria-expanded")).toBe("true")
    expect(target("toggle").textContent).toBe("Masquer")

    target("toggle").click()
    expect(target("value").classList.contains("hidden")).toBe(true)
    expect(target("toggle").textContent).toBe("Afficher")
  })

  it("copies the value, even masked, and says so for a moment, on the button and to screen readers", async () => {
    vi.useFakeTimers()
    const writeText = vi.fn(() => Promise.resolve())
    Object.defineProperty(navigator, "clipboard", { value: { writeText }, configurable: true })

    target("copy").click()
    await vi.waitFor(() => expect(target("copy").textContent).toBe("Copié"))
    expect(writeText).toHaveBeenCalledWith("4821")
    expect(target("status").textContent).toBe("Copié") // said to screen readers

    // A second tap restarts the delay, and the label comes back.
    target("copy").click()
    await Promise.resolve()
    vi.advanceTimersByTime(2000)
    await vi.waitFor(() => expect(target("copy").textContent).toBe("Copier"))
    expect(target("status").textContent).toBe("")
  })
})