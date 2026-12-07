FactoryBot.define do
  factory :store do
    household
    sequence(:name) { |n| "Magasin #{n}" }
  end
end
