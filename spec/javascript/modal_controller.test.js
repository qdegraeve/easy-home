import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import ModalController from "../../app/javascript/controllers/modal_controller"
import ModalLinkController from "../../app/javascript/controllers/modal_link_controller"

describe("modal dialog over the agenda", () => {
  let application

  beforeEach(async () => {
    document.body.innerHTML = `
      <a href="/agenda/days/2026-12-12" id="day" data-controller="modal-link" data-action="modal-link#route">12</a>
      <a href="/agenda/days/2026-12-09" id="week-day" data-controller="modal-link" data-action="modal-link#route"
         data-modal-link-inline-url-value="/agenda?day=2026-12-09&week=2026-12-09">9</a>
      <a href="/agenda/month?day=2026-12-10" id="month-day" data-turbo-action="replace"
         data-controller="modal-link"
         data-action="modal-link#route turbo:before-cache@document->modal-link#reset"
         data-modal-link-dialog-url-value="/agenda/days/2026-12-10">10</a>
      <dialog id="modal-dialog" data-controller="modal"
              data-action="turbo:frame-missing->modal#missing click->modal#clickOutside close->modal#clear">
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
    application.register("modal-link", ModalLinkController)
    await Promise.resolve()
  })

  afterEach(() => {
    application.stop()
    vi.unstubAllGlobals()
  })

  const dialog = () => document.getElementById("modal-dialog")
  const wide = (matches) => vi.stubGlobal("matchMedia", () => ({ matches }))

  it("loads a day in the dialog on a computer, as a page on a phone, decided at each click", () => {
    const link = document.getElementById("day")
    link.addEventListener("click", (event) => event.preventDefault())

    wide(true)
    link.click()
    expect(link.dataset.turboFrame).toBe("modal")

    wide(false)
    link.click()
    expect(link.dataset.turboFrame).toBeUndefined()
  })

  it("leads a day of the week below it on a computer, to its page on a phone, decided at each click", () => {
    const link = document.getElementById("week-day")
    link.addEventListener("click", (event) => event.preventDefault())

    wide(true)
    link.click()
    expect(link.getAttribute("href")).toBe("/agenda?day=2026-12-09&week=2026-12-09")
    expect(link.dataset.turboAction).toBe("replace")
    expect(link.dataset.turboFrame).toBeUndefined()

    wide(false)
    link.click()
    expect(link.getAttribute("href")).toBe("/agenda/days/2026-12-09")
    expect(link.dataset.turboAction).toBeUndefined()
    expect(link.dataset.turboFrame).toBeUndefined()
  })

  it("shows a day of the month in the dialog on a computer, under it on a phone, decided at each click", () => {
    const link = document.getElementById("month-day")
    link.addEventListener("click", (event) => event.preventDefault())

    wide(true)
    link.click()
    expect(link.getAttribute("href")).toBe("/agenda/days/2026-12-10")
    expect(link.dataset.turboFrame).toBe("modal")
    expect(link.dataset.turboAction).toBeUndefined()

    wide(false)
    link.click()
    expect(link.getAttribute("href")).toBe("/agenda/month?day=2026-12-10")
    expect(link.dataset.turboFrame).toBeUndefined()
    expect(link.dataset.turboAction).toBe("replace")
  })

  it("is left as it came in the cache of Turbo", () => {
    const link = document.getElementById("month-day")
    link.addEventListener("click", (event) => event.preventDefault())
    wide(true)
    link.click()

    document.dispatchEvent(new Event("turbo:before-cache"))

    expect(link.getAttribute("href")).toBe("/agenda/month?day=2026-12-10")
    expect(link.dataset.turboAction).toBe("replace")
    expect(link.dataset.turboFrame).toBeUndefined()
  })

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
})