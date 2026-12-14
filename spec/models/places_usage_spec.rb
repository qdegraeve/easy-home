require "rails_helper"

RSpec.describe PlacesUsage do
  include ActiveSupport::Testing::TimeHelpers

  let(:household) { create(:household) }

  describe ".record_details_call!" do
    it "counts the calls of the month in a single row" do
      2.times { described_class.record_details_call!(household) }

      expect(described_class.sole).to have_attributes(
        household:,
        month: Time.zone.today.beginning_of_month,
        details_count: 2
      )
    end

    it "counts each household and each month apart" do
      other = create(:household)
      described_class.record_details_call!(household)
      described_class.record_details_call!(other)
      travel_to(1.month.from_now) { described_class.record_details_call!(household) }

      expect(described_class.pluck(:details_count)).to eq([ 1, 1, 1 ])
    end
  end

  describe ".record_suggestions_call!" do
    it "counts the suggestions apart from the details, in the same row" do
      described_class.record_suggestions_call!(household)
      described_class.record_details_call!(household)
      described_class.record_suggestions_call!(household)

      expect(described_class.sole).to have_attributes(suggestions_count: 2, details_count: 1)
    end
  end

  describe ".limit_reached?" do
    it "is reached at the monthly limit of suggestions, until the next month" do
      5.times { described_class.record_suggestions_call!(household) }

      expect(described_class.limit_reached?(household)).to be(true)
      travel_to(1.month.from_now) { expect(described_class.limit_reached?(household)).to be(false) }
    end

    it "is reached at the monthly limit, for that household only, until the next month" do
      other = create(:household)
      3.times { described_class.record_details_call!(household) }

      expect(described_class.limit_reached?(household)).to be(true)
      expect(described_class.limit_reached?(other)).to be(false)
      travel_to(1.month.from_now) { expect(described_class.limit_reached?(household)).to be(false) }
    end

    it "is not reached just under the limit" do
      2.times { described_class.record_details_call!(household) }

      expect(described_class.limit_reached?(household)).to be(false)
    end
  end
end
