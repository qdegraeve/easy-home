FactoryBot.define do
  factory :recipe_cooking do
    recipe
    cooked_by { association :user }
    cooked_on { Time.zone.today }
  end
end
