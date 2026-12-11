import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import { Application } from "@hotwired/stimulus"
import { Turbo } from "@hotwired/turbo-rails"
import EscapeController from "../../app/javascript/controllers/escape_controller"

vi.mock("@hotwired/turbo-rails", () => ({ Turbo: { visit: vi.fn() } }))

describe("escape", () => {
  let application

  const escape = (target) => {
    target.dispatchEvent(new KeyboardEvent("keydown", { key: "Escape", bubbles: true, cancelable: true }))
  }

  beforeEach(async () => {
    document.body.innerHTML = `
      <div data-controller="escape" data-escape-url-value="/plants" data-action="keydown.esc@window->escape#up">
        <input id="field">
      </div>
      <dialog></dialog>`
    application = Application.start()
    application.register("escape", EscapeController)
    await Promise.resolve()
  })

  afterEach(() => {
    application.stop()
    Turbo.visit.mockClear()
  })

  it("leads one level up", () => {
    escape(document.body)
    expect(Turbo.visit).toHaveBeenCalledWith("/plants", { action: "replace" })
  })

  it("leaves Escape to a field and to an open dialog", () => {
    escape(document.getElementById("field"))
    document.querySelector("dialog").setAttribute("open", "")
    escape(document.body)
    expect(Turbo.visit).not.toHaveBeenCalled()
  })
})
