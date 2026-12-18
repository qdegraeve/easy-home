require "rails_helper"

RSpec.describe Households::Create do
  let(:user) { create(:user) }

  it "creates the household and makes the user its manager" do
    result = described_class.new.call(user:, params: { name: "Ma maison" })

    expect(result).to be_success
    expect(user.households.sole.name).to eq("Ma maison")
    expect(user.household_members.sole).to be_manager
  end

  it "fails without creating anything when the name is blank" do
    result = nil

    expect { result = described_class.new.call(user:, params: { name: "" }) }
      .not_to change { [ Household.count, HouseholdMember.count ] }
    expect(result.failure).to match([ :invalid, an_instance_of(Household) ])
  end

  it "takes the time zone given by the browser" do
    described_class.new.call(user:, params: { name: "Ma maison", time_zone: "Europe/Paris" })

    expect(user.households.sole.time_zone).to eq("Europe/Paris")
  end

  it "keeps the default time zone when the browser gives an unknown one" do
    described_class.new.call(user:, params: { name: "Ma maison", time_zone: "Mars/Olympus" })

    expect(user.households.sole.time_zone).to eq("Indian/Reunion")
  end
end
