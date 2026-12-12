import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import { Turbo } from "@hotwired/turbo-rails"
import ModalController from "../../app/javascript/controllers/modal_controller"

vi.mock("@hotwired/turbo-rails", () => ({ Turbo: { visit: vi.fn() } }))

describe("modal dialog over the agenda", () => {
  let application

  beforeEach(async () => {
    document.body.innerHTML = `
      <dialog id="modal-dialog" data-controller="modal"
              data-action="turbo:frame-missing->modal#missing click->modal#clickOutside cancel->modal#cancel
                              close->modal#clear turbo:submit-end->modal#changed
                              input->modal#editing turbo:submit-start->modal#sent turbo:frame-load->modal#open">
        <div id="inside">
        <form id="stay" data-turbo-frame="modal"><textarea id="note"></textarea></form>
        <turbo-frame id="modal" data-modal-target="frame" src="/agenda/days/2026-12-12">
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
    vi.mocked(Turbo.visit).mockClear()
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

  it("stays open for a form whose answer comes back in it, then refreshes the page behind once closed", () => {
    dialog().showModal()
    const form = document.getElementById("stay")

    form.dispatchEvent(new Event("turbo:submit-start", { bubbles: true }))
    expect(dialog().open).toBe(true)
    form.dispatchEvent(new CustomEvent("turbo:submit-end", { bubbles: true, detail: { success: true } }))
    expect(Turbo.visit).not.toHaveBeenCalled()

    dialog().close()
    expect(Turbo.visit).toHaveBeenCalledWith(window.location.href, { action: "replace" })
    dialog().showModal()
    dialog().close()
    expect(Turbo.visit).toHaveBeenCalledTimes(1)
  })

  it("stays open while the page refreshes itself, then closes when it leaves for another page", () => {
    dialog().showModal()
    const stream = document.createElement("turbo-stream")
    stream.setAttribute("action", "refresh")
    document.body.append(stream)

    stream.dispatchEvent(new CustomEvent("turbo:before-stream-render", { bubbles: true }))
    document.dispatchEvent(new CustomEvent("turbo:visit", { detail: { url: window.location.href } }))
    expect(dialog().open).toBe(true)

    document.dispatchEvent(new Event("turbo:load"))
    document.dispatchEvent(new CustomEvent("turbo:visit", { detail: { url: window.location.href } }))
    expect(dialog().open).toBe(false)
  })

  it("closes for another page even while a refresh is coming", () => {
    dialog().showModal()
    const stream = document.createElement("turbo-stream")
    stream.setAttribute("action", "refresh")
    document.body.append(stream)
    stream.dispatchEvent(new CustomEvent("turbo:before-stream-render", { bubbles: true }))

    document.dispatchEvent(new CustomEvent("turbo:visit", { detail: { url: "http://localhost/plants" } }))

    expect(dialog().open).toBe(false)
  })

  it("leaves for another page without refreshing the one left, even after a form answered in it", () => {
    dialog().showModal()
    const form = document.getElementById("stay")
    form.dispatchEvent(new CustomEvent("turbo:submit-end", { bubbles: true, detail: { success: true } }))

    document.dispatchEvent(new CustomEvent("turbo:before-visit", { detail: { url: "http://localhost/plants" } }))

    expect(dialog().open).toBe(false)
    expect(Turbo.visit).not.toHaveBeenCalled()
  })

  it("keeps a form being filled through a refresh of the page, until sent or closed", () => {
    dialog().showModal()
    const frame = document.querySelector("turbo-frame")

    document.getElementById("note").dispatchEvent(new Event("input", { bubbles: true }))
    expect(frame.hasAttribute("data-turbo-permanent")).toBe(true)
    document.getElementById("stay").dispatchEvent(new Event("turbo:submit-start", { bubbles: true }))
    expect(frame.hasAttribute("data-turbo-permanent")).toBe(false)

    document.getElementById("note").dispatchEvent(new Event("input", { bubbles: true }))
    frame.dispatchEvent(new Event("turbo:frame-load", { bubbles: true })) // a link followed in it
    expect(frame.hasAttribute("data-turbo-permanent")).toBe(false)

    document.getElementById("note").dispatchEvent(new Event("input", { bubbles: true }))
    dialog().close()
    expect(frame.hasAttribute("data-turbo-permanent")).toBe(false)
  })

  it("tells the Android app it opened once, not at each answer loaded in it", () => {
    const opened = vi.fn()
    dialog().addEventListener("modal:opened", opened)
    // happy-dom has no :modal; opened by showModal, the dialog is.
    const matches = Element.prototype.matches
    dialog().matches = (selector) => (selector === ":modal" ? dialog().open : matches.call(dialog(), selector))
    const frame = document.querySelector("turbo-frame")

    frame.dispatchEvent(new Event("turbo:frame-load", { bubbles: true }))
    frame.dispatchEvent(new Event("turbo:frame-load", { bubbles: true }))

    expect(dialog().open).toBe(true)
    expect(opened).toHaveBeenCalledTimes(1)
  })

  it("forgets a refresh that never came: a visit of the same page later closes it", () => {
    vi.useFakeTimers()
    dialog().showModal()
    const stream = document.createElement("turbo-stream")
    stream.setAttribute("action", "refresh")
    document.body.append(stream)
    stream.dispatchEvent(new CustomEvent("turbo:before-stream-render", { bubbles: true }))

    vi.advanceTimersByTime(2000)
    document.dispatchEvent(new CustomEvent("turbo:visit", { detail: { url: window.location.href } }))

    expect(dialog().open).toBe(false)
    vi.useRealTimers()
  })

  it("leaves the page behind as it is when nothing was done in it", () => {
    dialog().showModal()
    const form = document.getElementById("stay")
    form.dispatchEvent(new CustomEvent("turbo:submit-end", { bubbles: true, detail: { success: false } }))

    dialog().close()

    expect(Turbo.visit).not.toHaveBeenCalled()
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