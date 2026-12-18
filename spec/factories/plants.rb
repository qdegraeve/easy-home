FactoryBot.define do
  factory :plant do
    household
    sequence(:name) { |n| "Plante #{n}" }

    # Plant as created by Plants::Add: watering task, last watering in the log, open occurrence.
    trait :watered do
      transient do
        interval_days { 3 }
        last_watered_at { 1.day.ago.beginning_of_day }
      end

      after(:create) do |plant, context|
        task = create(:task, household: plant.household, subject: plant, interval_days: context.interval_days)
        create(:task_occurrence, :done, task:, completed_at: context.last_watered_at)
        next_due_on = task.recurrence.next_due_on(last_completed_on: context.last_watered_at.to_date)
        create(:task_occurrence, task:, due_on: next_due_on)
      end
    end
  end
end
