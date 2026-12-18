require "capybara/rspec"
require "capybara/cuprite"

Capybara.default_max_wait_time = 3
Capybara.disable_animation = true
Capybara.enable_aria_label = true

RSpec.configure do |config|
  config.before(:each, type: :system) do
    # Options go through driven_by: Rails registers the :cuprite driver again on each call
    # and would ignore a Capybara.register_driver(:cuprite) defined separately.
    driven_by(
      :cuprite,
      screen_size: [ 390, 844 ], # mobile first: the app runs in an Android webview
      options: {
        js_errors: true, # a JS error fails the spec
        # Chrome's cold start alone; a GitHub runner sometimes takes more than 15 s (ProcessTimeoutError). Excluded
        # from the time budget of the spec (spec/support/time_budget.rb), it never hides a slow spec.
        process_timeout: 40,
        timeout: 10,
        # Chromium runs as root in containers (Docker dev, CI): sandbox disabled.
        browser_options: { "no-sandbox" => nil }
      }
    )
    # Chrome's start, out of the budget: timed here, before the command below starts it (spec/support/time_budget.rb).
    TimeBudget.time_browser_boot { page.driver.browser }
    # Reduced motion: no View Transition then (lib/page_transitions.js), whose frozen pictures would catch a click made
    # while they play. transitions_spec.rb turns it off.
    page.driver.browser.page.command(
      "Emulation.setEmulatedMedia",
      features: [ { name: "prefers-reduced-motion", value: "reduce" } ]
    )
    # The browser in the time zone of the app, whatever the machine: a new household takes it (ADR 0033).
    page.driver.browser.page.command("Emulation.setTimezoneOverride", timezoneId: Time.zone.tzinfo.identifier)
  end
end
