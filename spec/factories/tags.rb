FactoryBot.define do
  factory :tag do
    sequence(:name) { |n| "Tag #{n}" }
    immutable { false }

    trait :immutable do
      immutable { true }
    end

    trait :with_tasks do
      transient do
        tasks_count { 2 }
      end

      after(:create) do |tag, evaluator|
        tasks = create_list(:task, evaluator.tasks_count)
        tag.tasks << tasks
      end
    end
  end
end
