FactoryBot.define do
  factory :task do
    sequence(:name) { |n| "Task #{n}" }
    description { "A detailed description of the task" }
    status { %w[new in_progress completed].sample }
    date { rand(1.year.from_now..2.years.from_now) }

    trait :with_tags do
      transient do
        tags_count { 2 }
      end

      after(:create) do |task, evaluator|
        tags = create_list(:tag, evaluator.tags_count)
        task.tags << tags
      end
    end

    trait :periodic do
      periodic_type { "daily" }
      periodic_number { 1 }
    end

    trait :monthly do
      periodic_type { "monthly" }
      periodic_number { 1 }
    end

    trait :even do
      periodic_type { "even" }
      periodic_number { nil }
    end

    trait :odd do
      periodic_type { "odd" }
      periodic_number { nil }
    end

    trait :dates do
      periodic_type { "dates" }
      periodic_number { 1 }
    end

    trait :with_children do
      transient do
        children_count { 2 }
      end

      after(:create) do |task, evaluator|
        create_list(:task, evaluator.children_count, parent: task)
      end
    end
  end
end
