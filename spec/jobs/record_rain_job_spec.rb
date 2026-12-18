require "rails_helper"
require "fugit"

RSpec.describe RecordRainJob do
  include ActiveSupport::Testing::TimeHelpers

  around { |example| travel_to(Time.zone.parse("2026-11-16 22:01")) { example.run } }

  it "records the rain of each household with an address" do
    located = create(:household, :located)
    create(:household)
    Weather.rain.result = 4

    described_class.perform_now

    expect(Rainfall.pluck(:household_id)).to eq([ located.id ])
  end

  it "goes on with the next households when one fails" do
    failing, next_one = create(:household, :located), create(:household, :located)
    allow(Plants::RecordRain).to receive(:new).and_wrap_original do |original|
      service = original.call
      allow(service).to receive(:call).and_wrap_original do |call, household:|
        raise ActiveRecord::ConnectionTimeoutError, "boom" if household == failing

        call.call(household:)
      end
      service
    end
    allow(Rails.error).to receive(:report)

    described_class.perform_now

    expect(Rails.error).to have_received(:report).with(kind_of(ActiveRecord::ConnectionTimeoutError),
                                                       context: { household_id: failing.id })
    expect(Rainfall.pluck(:household_id)).to eq([ next_one.id ])
  end

  it "waits for 10 pm in the time zone of each household (ADR 0033)" do
    at_reunion = create(:household, :located)
    create(:household, :located, time_zone: "Europe/Paris") # 7:01 pm there
    Weather.rain.result = 4

    described_class.perform_now

    expect(Rainfall.pluck(:household_id)).to eq([ at_reunion.id ])
  end

  it "records the day once, the runs before midnight finding it done" do
    create(:household, :located)
    Weather.rain.result = 4

    described_class.perform_now
    travel 1.hour
    described_class.perform_now

    expect(Rainfall.pluck(:fell_on)).to eq([ Date.new(2026, 11, 16) ])
  end

  it "is scheduled every hour in production" do
    schedule = YAML.load_file(Rails.root.join("config/recurring.yml")).dig("production", "record_rain")

    expect(schedule).to eq("class" => "RecordRainJob", "schedule" => "every hour at minute 1")
    expect(Fugit.parse_cronish(schedule["schedule"]).to_cron_s).to eq("1 * * * *")
  end
end
