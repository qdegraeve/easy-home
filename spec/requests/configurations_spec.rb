require "rails_helper"

RSpec.describe "Configurations", type: :request do
  it "serves the Android path configuration without authentication" do
    get android_v1_configuration_path

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("application/json")
    rules = response.parsed_body["rules"].to_h { |rule| [ rule["patterns"], rule["properties"] ] }
    expect(rules[[ ".*" ]]).to include("context" => "default", "uri" => "hotwire://fragment/web")
    expect(rules[[ "/new($|\\?)", "/edit($|\\?)" ]]).to include("context" => "modal", "pull_to_refresh_enabled" => false)
  end

  # Patterns are matched against the path and the query string: "($|\\?)" ends the path, with or without a query.
  # The last matching rule wins: the sign-in page ends with /new but must never open as a modal (the app froze after
  # signing in), and the home page clears the stack so that "back" never returns to the sign-in page.
  it "opens the sign-in pages and the home page in place of the whole stack, after the modal rule" do
    get android_v1_configuration_path

    patterns, properties = response.parsed_body["rules"].last.values_at("patterns", "properties")
    expect(patterns).to eq([ "^/($|\\?)", "/session/new($|\\?)", "/passwords/new($|\\?)" ])
    expect(properties).to include("context" => "default", "presentation" => "replace_root")
  end

  # Effective properties of a path, as the app computes them: every matching rule, the last one wins.
  def properties_for(path)
    response.parsed_body["rules"]
      .select { |rule| rule["patterns"].any? { |pattern| Regexp.new(pattern).match?(path) } }
      .reduce({}) { |properties, rule| properties.merge(rule["properties"]) }
  end

  it "opens the forms and the household choice as modals, and the home page in place of the whole stack" do
    get android_v1_configuration_path

    expect(properties_for("/plants/12")).to include("context" => "default")
    expect(properties_for("/plants/12/edit")).to include("context" => "modal")
    expect(properties_for("/tasks/12")).to include("context" => "modal") # the task sheet
    %w[/tasks/12/photos/3 /equipment/4/photos/5].each do |photo|
      expect(properties_for(photo)).to include("context" => "default", "pull_to_refresh_enabled" => false)
    end
    expect(properties_for("/house/tasks")).to include("context" => "default")
    # The agenda is pushed from today's page, its views replace each other; a day and what is late are modals.
    %w[/agenda /agenda?week=2026-12-07 /agenda/month?month=2026-12].each do |agenda|
      expect(properties_for(agenda)).to include("context" => "default")
      expect(properties_for(agenda)).not_to have_key("presentation")
    end
    %w[/agenda/days/2026-12-12 /agenda/late /agenda/late?from=today].each do |modal|
      expect(properties_for(modal)).to include("context" => "modal")
    end
    expect(properties_for("/households")).to include("context" => "modal")
    expect(properties_for("/households/new")).to include("context" => "modal")
    expect(properties_for("/households/3/edit")).to include("context" => "modal")
    expect(properties_for("/")).to include("context" => "default", "presentation" => "replace_root")
    expect(properties_for("/?notice=1")).to include("presentation" => "replace_root")
    # Until the native tabs, Maison and Journal are pushed: "back" returns to Aujourd'hui instead of leaving the app.
    expect(properties_for("/house")).not_to have_key("presentation")
    expect(properties_for("/journal")).not_to have_key("presentation") # now the history (the Android tab)
    expect(properties_for("/history")).to include("context" => "default")
    expect(properties_for("/history")).not_to have_key("presentation")
    expect(properties_for("/settings")).to include("context" => "default")
    expect(properties_for("/settings")).not_to have_key("presentation")
    expect(properties_for("/session/new")).to include("context" => "default", "presentation" => "replace_root")
  end

  it "matches the copy bundled in the Android app, used when the server cannot be reached" do
    bundled = Rails.root.join("android/app/src/main/assets/json/path-configuration.json")

    expect(JSON.parse(bundled.read)).to eq(JSON.parse(Rails.root.join("config/hotwire/android_v1.json").read))
  end
end
