import { beforeEach, describe, expect, it } from "vitest"
import WaitingChecks from "../../app/javascript/lib/waiting_checks"

describe("checks waiting for the network", () => {
  beforeEach(() => window.localStorage.clear())

  it("keeps the last gesture on an article, on the phone, and forgets it only once that one is sent", () => {
    const checks = new WaitingChecks()
    checks.keep("/courses/1/check", "post")
    checks.keep("/courses/2/check", "post")
    checks.keep("/courses/1/check", "delete")

    expect(new WaitingChecks().entries()).toEqual([["/courses/1/check", "delete"], ["/courses/2/check", "post"]])
    checks.forget("/courses/1/check", "post") // an older gesture was sent: the newer one still waits
    expect(checks.size).toBe(2)
    checks.forget("/courses/1/check", "delete")
    checks.forget("/courses/2/check", "post")
    expect(window.localStorage.getItem("shopping-waiting-checks")).toBeNull()
  })

  it("starts empty from a storage it cannot read, and keeps them for the page when it cannot write", () => {
    window.localStorage.setItem("shopping-waiting-checks", "{broken")
    expect(new WaitingChecks().size).toBe(0)

    const refusing = { getItem: () => null, setItem: () => { throw new Error("full") }, removeItem: () => {} }
    const checks = new WaitingChecks(refusing)
    checks.keep("/courses/1/check", "post")
    expect(checks.entries()).toEqual([["/courses/1/check", "post"]])
  })
})
