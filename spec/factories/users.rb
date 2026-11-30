FactoryBot.define do
  factory :user do
    sequence(:email) { |n| "user#{n}@example.com" }
    password { "passwordpassword" }
    # Most specs exercise the AI; an account is created without it (the column's default), see `without_ai`.
    ai_enabled { true }

    trait :without_ai do
      ai_enabled { false }
    end

    trait :with_household do
      after(:create) { |user| create(:household_member, user:) }
    end
  end
end
