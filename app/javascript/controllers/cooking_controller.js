import { Controller } from "@hotwired/stimulus"

const BEEPS = 3
const BEEP_SECONDS = 0.25
const BEEP_GAP_SECONDS = 0.4
const BEEP_HERTZ = 880

// The cooking mode of a recipe (docs/conception/cuisine.md, § 6): one step at a time, the ingredients drawer of a
// phone and the timers. Everything lives in the page: nothing is saved, a timer does not survive leaving it. The
// texts come from the server (I18n); "{current}", "{total}" and "{label}" stand for what the page fills in.
//
// Timers end by the clock, not by counting ticks, so a page that was hidden for a while rings as soon as it is seen
// again. A sound (Web Audio, no file) and a message that stays until dismissed say it.
export default class extends Controller {
  static targets = [
    "step", "counter", "previous", "next", "finish", "ingredients", "ingredientsButton", "timers", "alerts",
    "timerTemplate", "alertTemplate"
  ]
  static values = { index: { type: Number, default: 0 }, stepLabel: String, timerDone: String }

  timers = []
  nextTimerId = 0

  connect() {
    this.show()
    this.visibility = () => { if (document.visibilityState === "visible") this.tick() }
    document.addEventListener("visibilitychange", this.visibility)
  }

  disconnect() {
    document.removeEventListener("visibilitychange", this.visibility)
    clearInterval(this.interval)
    this.audio?.close?.()
  }

  previous() {
    this.indexValue = Math.max(this.indexValue - 1, 0)
    this.show()
  }

  next() {
    this.indexValue = Math.min(this.indexValue + 1, this.stepTargets.length - 1)
    this.show()
  }

  show() {
    const last = this.indexValue === this.stepTargets.length - 1

    this.stepTargets.forEach((step, index) => { step.hidden = index !== this.indexValue })
    this.counterTarget.textContent = this.stepLabelValue
      .replace("{current}", this.indexValue + 1)
      .replace("{total}", this.stepTargets.length)
    this.previousTarget.disabled = this.indexValue === 0
    this.nextTarget.hidden = last
    this.finishTargets.forEach((finish) => { finish.hidden = !last })
    window.scrollTo?.(0, 0)
  }

  toggleIngredients() {
    const open = !this.ingredientsTarget.hasAttribute("data-open")

    this.ingredientsTarget.toggleAttribute("data-open", open)
    this.ingredientsButtonTarget.setAttribute("aria-expanded", String(open))
  }

  startTimer(event) {
    const { minutes, label } = event.currentTarget.dataset

    this.prepareSound()
    this.timers.push({ id: this.nextTimerId++, label, endsAt: Date.now() + Number(minutes) * 60_000 })
    this.renderTimers()
    this.interval ||= setInterval(() => this.tick(), 1000)
  }

  cancelTimer(event) {
    const id = Number(event.currentTarget.closest("[data-timer-id]").dataset.timerId)

    this.timers = this.timers.filter((timer) => timer.id !== id)
    this.renderTimers()
  }

  dismissAlert(event) {
    event.currentTarget.closest("[role=alert]").remove()
  }

  tick() {
    const now = Date.now()
    const finished = this.timers.filter((timer) => timer.endsAt <= now)

    if (finished.length > 0) {
      this.timers = this.timers.filter((timer) => timer.endsAt > now)
      finished.forEach((timer) => this.announce(timer))
      this.ring()
      this.renderTimers()
    }
    this.timersTarget.querySelectorAll("[data-timer-id]").forEach((element) => {
      const timer = this.timers.find((candidate) => candidate.id === Number(element.dataset.timerId))
      if (timer) element.querySelector("[data-remaining]").textContent = remaining(timer.endsAt - now)
    })
    if (this.timers.length === 0) this.stopClock()
  }

  renderTimers() {
    this.timersTarget.replaceChildren(...this.timers.map((timer) => {
      const element = this.timerTemplateTarget.content.firstElementChild.cloneNode(true)

      element.dataset.timerId = timer.id
      element.querySelector("[data-label]").textContent = timer.label
      element.querySelector("[data-remaining]").textContent = remaining(timer.endsAt - Date.now())
      return element
    }))
    if (this.timers.length === 0) this.stopClock()
  }

  stopClock() {
    clearInterval(this.interval)
    this.interval = null
  }

  announce(timer) {
    const element = this.alertTemplateTarget.content.firstElementChild.cloneNode(true)

    element.querySelector("[data-message]").textContent = this.timerDoneValue.replace("{label}", timer.label)
    this.alertsTarget.append(element)
  }

  // A sound can only start after a gesture of the user: the audio context is made when a timer is started.
  prepareSound() {
    const AudioContext = window.AudioContext || window.webkitAudioContext

    if (!AudioContext) return

    this.audio ||= new AudioContext()
    this.audio.resume?.()
  }

  ring() {
    if (!this.audio) return

    for (let beep = 0; beep < BEEPS; beep++) {
      const oscillator = this.audio.createOscillator()
      const start = this.audio.currentTime + beep * BEEP_GAP_SECONDS

      oscillator.frequency.value = BEEP_HERTZ
      oscillator.connect(this.audio.destination)
      oscillator.start(start)
      oscillator.stop(start + BEEP_SECONDS)
    }
  }
}

// "19:59" for what is left, rounded up so that a timer never shows 0:00 while it still runs.
function remaining(milliseconds) {
  const seconds = Math.max(0, Math.ceil(milliseconds / 1000))

  return `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, "0")}`
}
