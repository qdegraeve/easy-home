import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import ModalController from "../../app/javascript/controllers/modal_controller"

describe("modal dialog over the agenda", () => {
  let application

  beforeEach(async () => {
    document.body.innerHTML = `
      <dialog id="modal-dialog" data-controller="modal"
              data-action="turbo:frame-missing->modal#missing click->modal#clickOutside cancel->modal#cancel
                              close->modal#clear">
        <div id="inside"><turbo-frame id="modal" data-modal-target="frame" src="/agenda/days/2026-12-12">
          <h1>Samedi 12 décembre</h1>
        </turbo-frame></div>
      </dialog>`
    // JSDOM has no modal dialogs: the open attribute stands for them.
    HTMLDialogElement.prototype.showModal = function () { this.setAttribute("open", "") }
    HTMLDialogElement.prototype.close = function () {
      this.removeAttribute("open")
      this.dispatchEvent(new Event("close"))
    }
    application = Application.start()
    application.register("modal", ModalController)
    await Promise.resolve()
  })

  afterEach(() => {
    application.stop()
    vi.unstubAllGlobals()
  })

  const dialog = () => document.getElementById("modal-dialog")
  const motion = (matches) => vi.stubGlobal("matchMedia", () => ({ matches }))
  // Less movement asked, unless a test says otherwise: closed at once.
  beforeEach(() => motion(false))

  it("closes on a click outside only, then empties its frame", () => {
    dialog().showModal()

    document.getElementById("inside").click()
    expect(dialog().open).toBe(true)

    dialog().dispatchEvent(new MouseEvent("click", { bubbles: true }))
    expect(dialog().open).toBe(false)
    expect(document.querySelector("turbo-frame").innerHTML).toBe("")
    expect(document.querySelector("turbo-frame").hasAttribute("src")).toBe(false)
  })

  it("closes when an action in it leaves for the page", () => {
    dialog().showModal()

    document.dispatchEvent(new Event("turbo:submit-start"))

    expect(dialog().open).toBe(false)
  })

  it("shows a response without the frame as a page", () => {
    const visit = vi.fn()
    const response = { ok: false }
    const event = new CustomEvent("turbo:frame-missing", { bubbles: true, cancelable: true,
                                                          detail: { response, visit } })

    document.querySelector("turbo-frame").dispatchEvent(event)

    expect(event.defaultPrevented).toBe(true)
    expect(visit).toHaveBeenCalledWith(response)
  })

  it("goes back down the way it came before closing, unless the device asks for less movement", () => {
    motion(true)
    dialog().showModal()

    dialog().dispatchEvent(new Event("cancel", { cancelable: true }))
    expect(dialog().open).toBe(true)
    expect(dialog().classList.contains("closing")).toBe(true)

    dialog().dispatchEvent(new Event("animationend"))
    expect(dialog().open).toBe(false)
    expect(dialog().classList.contains("closing")).toBe(false)

    motion(false)
    dialog().showModal()
    dialog().dispatchEvent(new MouseEvent("click", { bubbles: true }))
    expect(dialog().open).toBe(false)
  })

  it("closes at once when the page is cached, and opens again while going down, its frame kept", () => {
    motion(true)
    dialog().showModal()
    dialog().dispatchEvent(new Event("cancel", { cancelable: true }))

    application.getControllerForElementAndIdentifier(dialog(), "modal").open()
    expect(dialog().open).toBe(true)
    expect(dialog().classList.contains("closing")).toBe(false)
    expect(document.querySelector("turbo-frame").textContent).toContain("Samedi 12 décembre")

    document.dispatchEvent(new Event("turbo:before-cache"))
    expect(dialog().open).toBe(false)
  })
})