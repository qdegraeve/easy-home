FactoryBot.define do
  factory :comment do
    transient { plant { association :plant } } # the subject of most comments
    subject { plant }
    household { subject.household }
    author { association :user }
    body { "Les feuilles du bas jaunissent." }
  end
end
