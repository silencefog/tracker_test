FactoryBot.define do
  factory :task do
    sequence(:name) { |n| "Task #{n}" }
    description { "A detailed description of the task" }
    status { %w[pending in_progress completed].sample }
    datetime { rand(1.year.from_now..2.years.from_now) }

    trait :with_tags do
      transient do
        tags_count { 2 }
      end

      after(:create) do |task, evaluator|
        tags = create_list(:tag, evaluator.tags_count)
        task.tags << tags
      end
    end
  end
end
