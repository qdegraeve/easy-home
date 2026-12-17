FactoryBot.define do
  factory :recipe_rating do
    recipe
    user
    value { 1 }
  end
end
