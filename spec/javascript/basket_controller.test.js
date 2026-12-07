import { Application } from "@hotwired/stimulus"
import { afterEach, describe, expect, it, vi } from "vitest"
import BasketController from "../../app/javascript/controllers/basket_controller"

describe("basket controller", () => {
  let application

  const start = async (count) => {
    document.body.innerHTML = `
      <div id="basket-wrapper" data-controller="basket" data-basket-count-value="${count}"
           data-action="background-submit:counted@document->basket#count"
           data-basket-label-one-value="Panier : COUNT article" data-basket-label-other-value="Panier : COUNT articles">
        <button id="open" data-basket-target="button" data-action="basket#open">
          Panier <span id="number" data-basket-target="number">${count}</span>
        </button>
        <dialog id="dialog" data-basket-target="dialog"
                data-action="click->basket#closeOutside submit->basket#closeOnRemove">
          <p id="inside">Lait</p>
          <form id="quantity"></form>
          <form id="remove" data-background-submit-remove></form>
          <button id="close" data-action="basket#close">Fermer</button>
        </dialog>
      </div>`
    application = Application.start()
    application.register("basket", BasketController)
    await Promise.resolve()
  }

  const dialog = () => document.getElementById("dialog")
  const click = (id) => document.getElementById(id).dispatchEvent(new MouseEvent("click", { bubbles: true }))
  const morphAttribute = (target, attributeName) => {
    const event = new CustomEvent("turbo:before-morph-attribute", {
      bubbles: true, cancelable: true, detail: { attributeName, mutationType: "removed" }
    })
    target.dispatchEvent(event)
    return event
  }

  afterEach(() => {
    application.stop()
    vi.restoreAllMocks()
  })

  it("opens from its button, closes on its close button and on a click outside, not inside", async () => {
    await start(2)

    click("open")
    expect(dialog().open).toBe(true)
    click("inside")
    expect(dialog().open).toBe(true)
    click("close")
    expect(dialog().open).toBe(false)
    click("open")
    click("dialog")
    expect(dialog().open).toBe(false)
  })

  it("closes before Turbo keeps the page for back", async () => {
    await start(2)

    click("open")
    document.dispatchEvent(new CustomEvent("turbo:before-cache"))
    expect(dialog().open).toBe(false)
  })

  it("closes for the toast of a removed article, not for another form", async () => {
    await start(2)
    const submit = (id) => document.getElementById(id).dispatchEvent(new Event("submit", { bubbles: true }))

    click("open")
    submit("quantity")
    expect(dialog().open).toBe(true)
    submit("remove")
    expect(dialog().open).toBe(false)
  })

  it("shows the number counted by the list at once, its label, and hides the button when empty", async () => {
    await start(1)
    const counted = (value) => {
      document.dispatchEvent(new CustomEvent("background-submit:counted", { detail: { count: value } }))
    }
    const button = () => document.getElementById("open")

    counted(3)
    expect(document.getElementById("number").textContent).toBe("3")
    expect(button().getAttribute("aria-label")).toBe("Panier : 3 articles")
    expect(button().hidden).toBe(false)
    document.getElementById("number").textContent = "2" // a refresh puts the number of the server back
    counted(3)
    expect(document.getElementById("number").textContent).toBe("3")
    counted(1)
    expect(button().getAttribute("aria-label")).toBe("Panier : 1 article")
    click("open")
    counted(0)
    expect(button().hidden).toBe(true)
    expect(dialog().open).toBe(false)
  })

  it("stays open while the list is refreshed by morphing, other attributes changing", async () => {
    await start(2)

    expect(morphAttribute(dialog(), "open").defaultPrevented).toBe(true)
    expect(morphAttribute(dialog(), "class").defaultPrevented).toBe(false)
    expect(morphAttribute(document.getElementById("inside"), "open").defaultPrevented).toBe(false)
  })

  it("bounces its button when the number grows, never on the first showing nor when it shrinks", async () => {
    const animate = vi.fn()
    HTMLElement.prototype.animate = animate
    await start(2)
    expect(animate).not.toHaveBeenCalled()

    document.getElementById("basket-wrapper").dataset.basketCountValue = "3"
    await new Promise((resolve) => setTimeout(resolve))
    expect(animate).toHaveBeenCalledTimes(1)

    document.getElementById("basket-wrapper").dataset.basketCountValue = "1"
    await new Promise((resolve) => setTimeout(resolve))
    expect(animate).toHaveBeenCalledTimes(1)
    delete HTMLElement.prototype.animate
  })
})
