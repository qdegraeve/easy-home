import { Application } from "@hotwired/stimulus"
import { afterEach, beforeEach, describe, expect, it, vi } from "vitest"
import CookingController from "../../app/javascript/controllers/cooking_controller"

describe("cooking controller", () => {
  let application
  let oscillators

  beforeEach(async () => {
    vi.useFakeTimers()
    window.scrollTo = vi.fn()
    oscillators = []
    window.AudioContext = class {
      currentTime = 0
      destination = {}
      resume() {}
      close() {}
      createOscillator() {
        const oscillator = { frequency: {}, connect() {}, start: vi.fn(), stop: vi.fn() }
        oscillators.push(oscillator)
        return oscillator
      }
    }
    document.body.innerHTML = `
      <div data-controller="cooking" data-cooking-step-label-value="Étape {current} sur {total}"
           data-cooking-timer-done-value="Minuteur terminé : {label}">
        <p data-cooking-target="counter"></p>
        <div data-cooking-target="timers"></div>
        <div data-cooking-target="alerts"></div>
        <aside data-cooking-target="ingredients" class="hidden"></aside>
        <section data-cooking-target="step">Un</section>
        <section data-cooking-target="step">
          Deux <button data-action="cooking#startTimer" data-minutes="20" data-label="Étape 2 · 20 min">Lancer</button>
        </section>
        <section data-cooking-target="step">
          Trois <button data-action="cooking#startTimer" data-minutes="1" data-label="Étape 3 · 1 min">Lancer</button>
        </section>
        <button data-cooking-target="previous" data-action="cooking#previous">Précédente</button>
        <button data-cooking-target="ingredientsButton" data-action="cooking#toggleIngredients">Ingrédients</button>
        <button data-cooking-target="next" data-action="cooking#next">Suivante</button>
        <form data-cooking-target="finish" hidden><button>Terminé</button></form>
        <template data-cooking-target="timerTemplate">
          <span role="timer"><span data-label></span> · <span data-remaining></span>
            <button data-action="cooking#cancelTimer">x</button></span>
        </template>
        <template data-cooking-target="alertTemplate">
          <p role="alert"><span data-message></span><button data-action="cooking#dismissAlert">OK</button></p>
        </template>
      </div>`
    application = Application.start()
    application.register("cooking", CookingController)
    await vi.advanceTimersByTimeAsync(0)
  })

  afterEach(() => {
    application.stop()
    vi.useRealTimers()
  })

  const steps = () => [...document.querySelectorAll("[data-cooking-target=step]")]
  const shown = () => steps().findIndex((step) => !step.hidden)
  const press = (text) => [...document.querySelectorAll("button")].find((b) => b.textContent.trim() === text).click()
  const counter = () => document.querySelector("[data-cooking-target=counter]").textContent
  const finish = () => document.querySelector("[data-cooking-target=finish]")

  describe("steps", () => {
    it("starts on the first step, with Précédente disabled and no Terminé", () => {
      expect(shown()).toBe(0)
      expect(counter()).toBe("Étape 1 sur 3")
      expect(document.querySelector("[data-cooking-target=previous]").disabled).toBe(true)
      expect(finish().hidden).toBe(true)
    })

    it("moves forward and back, and offers Terminé instead of Suivante on the last step", () => {
      press("Suivante")
      expect(shown()).toBe(1)
      expect(counter()).toBe("Étape 2 sur 3")
      expect(document.querySelector("[data-cooking-target=previous]").disabled).toBe(false)

      press("Suivante")
      expect(shown()).toBe(2)
      expect(document.querySelector("[data-cooking-target=next]").hidden).toBe(true)
      expect(finish().hidden).toBe(false)

      press("Précédente")
      expect(shown()).toBe(1)
      expect(document.querySelector("[data-cooking-target=next]").hidden).toBe(false)
      expect(finish().hidden).toBe(true)
    })

    it("never goes before the first step", () => {
      press("Précédente")

      expect(shown()).toBe(0)
    })
  })

  describe("ingredients drawer", () => {
    it("opens and closes, and says so", () => {
      const drawer = document.querySelector("aside")
      const button = document.querySelector("[data-cooking-target=ingredientsButton]")

      button.click()
      expect(drawer.hasAttribute("data-open")).toBe(true)
      expect(button.getAttribute("aria-expanded")).toBe("true")

      button.click()
      expect(drawer.hasAttribute("data-open")).toBe(false)
      expect(button.getAttribute("aria-expanded")).toBe("false")
    })
  })

  describe("timers", () => {
    // The buttons of a new timer get their action a moment later (Stimulus watches the page).
    const start = async (step) => {
      steps()[step].querySelector("button").click()
      await vi.advanceTimersByTimeAsync(0)
    }
    const running = () => [...document.querySelectorAll("[role=timer]")].map((el) => el.textContent.replace(/\s+/g, " ").trim())

    it("counts down a timer that stays visible", async () => {
      await start(1)
      expect(running()).toEqual(["Étape 2 · 20 min · 20:00 x"])

      await vi.advanceTimersByTimeAsync(61_000)

      expect(running()).toEqual(["Étape 2 · 20 min · 18:59 x"])
    })

    it("runs several timers at once and cancels one alone", async () => {
      await start(1)
      await vi.advanceTimersByTimeAsync(10_000)
      await start(2)
      expect(running()).toHaveLength(2)

      document.querySelector("[role=timer] button").click()

      expect(running()).toEqual(["Étape 3 · 1 min · 1:00 x"])
    })

    it("rings and says it, once, when a timer ends, until the message is dismissed", async () => {
      await start(2)

      await vi.advanceTimersByTimeAsync(60_000)

      expect(running()).toEqual([])
      expect(document.querySelector("[role=alert]").textContent).toContain("Minuteur terminé : Étape 3 · 1 min")
      expect(oscillators).toHaveLength(3)
      expect(oscillators.every((oscillator) => oscillator.start.mock.calls.length === 1)).toBe(true)

      await vi.advanceTimersByTimeAsync(5_000)
      expect(oscillators).toHaveLength(3)

      press("OK")
      expect(document.querySelector("[role=alert]")).toBeNull()
    })

    it("does not ring a timer that was cancelled", async () => {
      await start(2)
      document.querySelector("[role=timer] button").click()

      await vi.advanceTimersByTimeAsync(120_000)

      expect(document.querySelector("[role=alert]")).toBeNull()
      expect(oscillators).toHaveLength(0)
    })

    it("still announces the end without a sound when the browser has no Web Audio", async () => {
      delete window.AudioContext
      await start(2)

      await vi.advanceTimersByTimeAsync(60_000)

      expect(document.querySelector("[role=alert]")).not.toBeNull()
    })
  })
})
