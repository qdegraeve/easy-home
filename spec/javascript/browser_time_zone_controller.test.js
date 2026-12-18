import { Application } from "@hotwired/stimulus"
import { afterEach, describe, expect, it, vi } from "vitest"
import BrowserTimeZoneController from "../../app/javascript/controllers/browser_time_zone_controller"

describe("the time zone of a new household", () => {
  let application

  const start = async (timeZone) => {
    vi.spyOn(Intl.DateTimeFormat.prototype, "resolvedOptions").mockReturnValue({ timeZone })
    document.body.innerHTML = `<input type="hidden" value="Indian/Reunion" data-controller="browser-time-zone">`
    application = Application.start()
    application.register("browser-time-zone", BrowserTimeZoneController)
    await new Promise((resolve) => setTimeout(resolve, 0))
    return document.querySelector("input").value
  }

  afterEach(() => {
    application.stop()
    vi.restoreAllMocks()
  })

  it("takes the time zone of the browser", async () => {
    expect(await start("Europe/Paris")).toBe("Europe/Paris")
  })

  it("keeps the default one when the browser gives none", async () => {
    expect(await start(undefined)).toBe("Indian/Reunion")
  })
})