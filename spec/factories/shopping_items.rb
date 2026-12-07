FactoryBot.define do
  factory :shopping_item do
    household
    sequence(:name) { |n| "Article #{n}" }

    trait :checked do
      checked_at { Time.current }
    end

    trait :cleared do
      checked_at { 1.hour.ago }
      cleared_at { Time.current }
    end
  end
end
