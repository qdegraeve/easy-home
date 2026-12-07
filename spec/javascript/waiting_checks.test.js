import { beforeEach, describe, expect, it } from "vitest"
import WaitingChecks from "../../app/javascript/lib/waiting_checks"

describe("checks waiting for the network", () => {
  beforeEach(() => window.localStorage.clear())

  it("keeps the last gesture on an article, on the phone, and forgets it only once that one is sent", () => {
    const checks = new WaitingChecks("checks-1")
    checks.keep("/courses/1/check", "post")
    checks.keep("/courses/2/check", "post")
    checks.keep("/courses/1/check", "delete")

    expect(new WaitingChecks("checks-1").entries()).toEqual([["/courses/1/check", "delete"], ["/courses/2/check", "post"]])
    checks.forget("/courses/1/check", "post") // an older gesture was sent: the newer one still waits
    expect(checks.size).toBe(2)
    checks.forget("/courses/1/check", "delete")
    checks.forget("/courses/2/check", "post")
    expect(window.localStorage.getItem("checks-1")).toBeNull()
  })

  it("starts empty from a storage it cannot read, and keeps them for the page when it cannot write", () => {
    window.localStorage.setItem("checks-1", "{broken")
    expect(new WaitingChecks("checks-1").size).toBe(0)

    const refusing = { getItem: () => null, setItem: () => { throw new Error("full") }, removeItem: () => {} }
    const checks = new WaitingChecks("checks-1", refusing)
    checks.keep("/courses/1/check", "post")
    expect(checks.entries()).toEqual([["/courses/1/check", "post"]])
  })

  it("reads the phone again before each change, and keeps each user apart", () => {
    const page = new WaitingChecks("checks-1")
    const pageLeft = new WaitingChecks("checks-1")
    page.keep("/courses/1/check", "post")
    pageLeft.keep("/courses/2/check", "post")
    pageLeft.forget("/courses/2/check", "post")

    expect(new WaitingChecks("checks-1").entries()).toEqual([["/courses/1/check", "post"]])
    expect(new WaitingChecks("checks-2").size).toBe(0)
  })
})
