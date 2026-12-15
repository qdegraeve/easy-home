FactoryBot.define do
  factory :recipe do
    household
    sequence(:name) { |n| "Recette #{n}" }
  end
end
