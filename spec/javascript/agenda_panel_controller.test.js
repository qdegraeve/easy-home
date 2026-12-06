import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import { Turbo } from "@hotwired/turbo-rails"
// Hoisted above the imports: the controller gets this Turbo.
vi.mock("@hotwired/turbo-rails", () => ({ Turbo: { visit: vi.fn() } }))
import AgendaPanelController from "../../app/javascript/controllers/agenda_panel_controller"

describe("agenda panel controller", () => {
  let application

  const start = async (closeUrl) => {
    document.body.innerHTML = `
      <div data-controller="agenda-panel" ${closeUrl ? `data-agenda-panel-close-url-value="${closeUrl}"` : ""}
           data-action="turbo:before-render@document->agenda-panel#prepare click@document->agenda-panel#closeOutside
                        keydown.esc@window->agenda-panel#close">
        <h2 id="title">Du 16 nov. au 22 nov.</h2>
        <a id="day" href="/agenda?week=2026-11-16&day=2026-11-18">18</a>
        ${closeUrl ? `<section id="panel" data-agenda-panel-target="panel"><p id="inside">Mardi</p>
          <input id="field"></section>` : ""}
      </div>
      <dialog id="dialog"><p id="in-dialog">En retard</p></dialog>`
    application = Application.start()
    application.register("agenda-panel", AgendaPanelController)
    await Promise.resolve()
  }

  const click = (id) => {
    document.getElementById(id).dispatchEvent(new MouseEvent("click", { bubbles: true, cancelable: true, button: 0 }))
  }

  afterEach(() => {
    application.stop()
    vi.mocked(Turbo.visit).mockClear()
    delete document.documentElement.dataset.houseMove
  })

  it("closes on a click beside the panel, as a dialog", async () => {
    await start("/agenda?week=2026-11-16")

    click("title")

    expect(Turbo.visit).toHaveBeenCalledWith("/agenda?week=2026-11-16", { action: "replace" })
  })

  it("stays open on a click in it, on a link (another day) or with a dialog open", async () => {
    await start("/agenda?week=2026-11-16")
    document.getElementById("day").addEventListener("click", (event) => event.preventDefault())

    click("inside")
    click("day")
    document.getElementById("dialog").setAttribute("open", "")
    click("title")

    expect(Turbo.visit).not.toHaveBeenCalled()
  })

  it("closes on Escape, unless typed in a field", async () => {
    await start("/agenda?week=2026-11-16")

    document.getElementById("field").dispatchEvent(new KeyboardEvent("keydown", { key: "Escape", bubbles: true }))
    expect(Turbo.visit).not.toHaveBeenCalled()

    window.dispatchEvent(new KeyboardEvent("keydown", { key: "Escape" }))
    expect(Turbo.visit).toHaveBeenCalledWith("/agenda?week=2026-11-16", { action: "replace" })
  })

  it("does nothing without a panel, and clears a move of Maison before a page is drawn", async () => {
    await start(null)
    document.documentElement.dataset.houseMove = "none"

    click("title")
    window.dispatchEvent(new KeyboardEvent("keydown", { key: "Escape" }))
    document.dispatchEvent(new CustomEvent("turbo:before-render"))

    expect(Turbo.visit).not.toHaveBeenCalled()
    expect(document.documentElement.dataset.houseMove).toBeUndefined()
  })
})
