require "rails_helper"

# The Android app is the pages alone (ADR 0014): each native component has its controller, and the other way round; no
# tabs nor top bar come back.
RSpec.describe "Android shell" do
  let(:source) { Rails.root.join("android/app/src/main") }
  let(:kotlin) { source.glob("kotlin/**/*.kt").map(&:read).join }
  let(:layouts) { source.glob("res/layout/*.xml").map(&:read).join }

  it "registers the components the pages know" do
    controllers = Rails.root.glob("app/javascript/controllers/bridge/*_controller.js")
    components = controllers.map { |path| path.basename("_controller.js").to_s }

    expect(kotlin.scan(/BridgeComponentFactory\("(\w+)"/).flatten).to match_array(components)
  end

  it "has neither tabs nor top bar nor floating button" do
    expect(layouts).to include("NavigatorHost")
    expect(layouts).not_to match(/BottomNavigationView|Toolbar|FloatingActionButton/)
  end
end
