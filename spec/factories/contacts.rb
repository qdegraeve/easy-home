FactoryBot.define do
  factory :contact do
    household
    sequence(:name) { |n| "Adresse #{n}" }
    category { "other" }
  end
end
