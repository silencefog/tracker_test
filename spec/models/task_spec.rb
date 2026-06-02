require 'rails_helper'

RSpec.describe Task, type: :model do
  describe "constants" do
    it "defines STATUSES" do
      expect(Task::STATUSES).to match_array(%w[new in_progress completed cancelled])
    end

    it "STATUSES is frozen" do
      expect(Task::STATUSES).to be_frozen
    end
  end
  describe 'associations' do
    it { is_expected.to have_and_belong_to_many(:tags) }
  end

  describe 'DB schema' do
    it { is_expected.to have_db_column(:name).of_type(:string) }
    it { is_expected.to have_db_column(:description).of_type(:text) }
    it { is_expected.to have_db_column(:status).of_type(:string) }
    it { is_expected.to have_db_column(:date).of_type(:datetime) }
    it { is_expected.to have_db_column(:created_at).of_type(:datetime).with_options(null: false) }
    it { is_expected.to have_db_column(:updated_at).of_type(:datetime).with_options(null: false) }
  end

  describe "validations" do
    subject { build(:task) }

    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_presence_of(:description) }
    it { is_expected.to validate_presence_of(:status) }
    it { is_expected.to validate_inclusion_of(:status).in_array(Task::STATUSES) }
    it { is_expected.to validate_presence_of(:date) }
  end

  describe "basic CRUD" do
    it "creates a task with valid attributes" do
      expect { create(:task, name: "new task") }.to change(Task, :count).by(1)
    end

    it "updates a task" do
      task = create(:task, name: "old name")
      expect { task.update!(name: "new name") }
        .to change { task.reload.name }.from("Old name").to("New name")
    end

    it "destroys a task" do
      task = create(:task)
      expect { task.destroy! }.to change(Task, :count).by(-1)
    end
  end

  # ========== Has and Belongs to Many поведение ==========
  describe "habtm relationship" do
    let(:task) { create(:task) }

    it "appends tags with <<" do
      tags = create_list(:tag, 2)
      task.tags << tags
      expect(task.tags.count).to eq(2)
      expect(task.tag_ids).to match_array(tags.map(&:id))
    end

    it "appends a single tag" do
      tag = create(:tag)
      task.tags << tag
      expect(task.tags).to include(tag)
    end

    it "assigns tag_ids with =" do
      tags = create_list(:tag, 3)
      task.tag_ids = tags.map(&:id)
      expect(task.tags).to match_array(tags)
    end

    it "clears all associations" do
      task = create(:task, :with_tags, tags_count: 2)
      task.tag_ids = []
      expect(task.tags).to be_empty
    end

    it "can be built with nested factory" do
      task = create(:task, :with_tags, tags_count: 2)
      expect(task.tags.count).to eq(2)
      expect(task.tags.first).to be_a(Tag)
    end
  end

  # ========== Удаление и зависимость соединительной таблицы ==========
  describe "join table cleanup on destroy" do
    let!(:task) { create(:task, :with_tags, tags_count: 2) }
    let(:tag_ids) { task.tag_ids }

    it "removes all associations from the join table" do
      expect { task.destroy! }.to change { task.tags.count }.from(2).to(0)
    end

    it "keeps associated tags in database" do
      ids = tag_ids
      task.destroy!
      expect(Tag.where(id: ids).count).to eq(2)
    end

    it "associated tags no longer reference the destroyed task" do
      task.destroy!
      tag_ids.each do |tag_id|
        tag = Tag.find(tag_id)
        expect(tag.task_ids).not_to include(task.id)
      end
    end

    it "handles empty association on destroy" do
      empty_task = create(:task)
      expect { empty_task.destroy! }.not_to raise_error
    end
  end

  # ========== Колбэк normalize_name ==========
  describe "before_save :normalize_name" do
    it "strips leading whitespace" do
      task = create(:task, name: "  learn rails")
      expect(task.name).to eq("Learn rails")
    end

    it "strips trailing whitespace" do
      task = create(:task, name: "learn rails  ")
      expect(task.name).to eq("Learn rails")
    end

    it "collapses multiple spaces into one" do
      task = create(:task, name: "learn   ruby   on   rails")
      expect(task.name).to eq("Learn ruby on rails")
    end

    it "capitalizes first letter" do
      task = create(:task, name: "learn rails")
      expect(task.name).to eq("Learn rails")
    end

    it "preserves original case of remaining letters" do
      task = create(:task, name: "learn RUBY on RAILS")
      expect(task.name).to eq("Learn RUBY on RAILS")
    end

    it "capitalizes first cyrillic letter" do
      task = create(:task, name: "изучить рельсы")
      expect(task.name).to eq("Изучить рельсы")
    end

    it "handles cyrillic with spaces" do
      task = create(:task, name: "  изучить ruby on rails  ")
      expect(task.name).to eq("Изучить ruby on rails")
    end

    it "preserves cyrillic mixed case" do
      task = create(:task, name: "изучить Ruby НА Рельсах")
      expect(task.name).to eq("Изучить Ruby НА Рельсах")
    end

    it "handles already capitalized name" do
      task = create(:task, name: "Learn rails")
      expect(task.name).to eq("Learn rails")
    end

    it "normalizes on update" do
      task = create(:task, name: "original")
      task.update!(name: "  updated name  ")
      expect(task.reload.name).to eq("Updated name")
    end

    it "handles single-character name" do
      task = create(:task, name: "a")
      expect(task.name).to eq("A")
    end

    it "handles single cyrillic character" do
      task = create(:task, name: "я")
      expect(task.name).to eq("Я")
    end

    it "does not raise error when name is nil (validations catch it)" do
      task = build(:task, name: nil)
      task.valid?
      expect(task.errors[:name]).to include("can't be blank")
    end
  end
end
