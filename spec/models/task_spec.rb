require 'rails_helper'

RSpec.describe Task, type: :model do
  describe "constants" do
    it "defines STATUSES" do
      expect(Task::STATUSES).to match_array(%w[new in_progress completed cancelled periodic])
    end

    it "STATUSES is frozen" do
      expect(Task::STATUSES).to be_frozen
    end
  end
  describe 'associations' do
    it { is_expected.to have_and_belong_to_many(:tags) }
    it { is_expected.to belong_to(:parent).class_name("Task").optional }
    it { is_expected.to have_many(:children).class_name("Task").with_foreign_key(:parent_id).dependent(:destroy) }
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

  describe "parent-child relationship" do
    it "can have a parent task" do
      parent = create(:task, name: "parent")
      child = create(:task, name: "child", parent: parent)
      expect(child.parent).to eq(parent)
    end

    it "can have multiple children" do
      parent = create(:task, :with_children, children_count: 3)
      expect(parent.children.count).to eq(3)
    end

    it "destroys children when parent is destroyed" do
      parent = create(:task)
      create(:task, parent: parent)
      expect { parent.destroy! }.to change(Task, :count).by(-2) # родитель + ребёнок
    end

    it "does not destroy parent when child is destroyed" do
      parent = create(:task)
      child = create(:task, parent: parent)
      expect { child.destroy! }.to change(Task, :count).by(-1)
      expect(Task.exists?(parent.id)).to eq(true)
    end

    it "can be root (no parent)" do
      task = create(:task)
      expect(task.parent).to be_nil
    end
  end

  describe "after_update :sync_to_children" do
    let!(:parent) { create(:task, :periodic, name: "Parent task", description: "Parent desc", status: "periodic", date: Time.zone.parse("2026-06-02 10:00:00")) }
    let!(:child1) { create(:task, parent: parent, name: "Child 1", description: "Child desc 1", status: "new", date: Time.zone.parse("2026-06-02 10:00:00"), periodic_type: nil, periodic_number: nil) }
    let!(:child2) { create(:task, parent: parent, name: "Child 2", description: "Child desc 2", status: "completed", date: Time.zone.parse("2026-06-04 10:00:00"), periodic_type: nil, periodic_number: nil) }

    it "syncs all changed fields to children" do
      parent.update!(name: "Updated parent", description: "Updated desc", status: "in_progress")
      child1.reload
      child2.reload
      expect(child1.name).to eq("Updated parent")
      expect(child1.description).to eq("Updated desc")
      expect(child1.status).to eq("new")
      expect(child2.name).to eq("Updated parent")
      expect(child2.description).to eq("Updated desc")
      expect(child2.status).to eq("completed")
    end

    it "shifts time by same delta on same day" do
      # 10:00 → 12:00, дельта +2 часа
      parent.update!(date: Time.zone.parse("2026-06-02 12:00:00"))
      child1.reload
      expect(child1.date).to eq(Time.zone.parse("2026-06-02 12:00:00"))
    end

    it "shifts time by same delta across days" do
      # 10:00 → 22:00, дельта +12 часов, у ребёнка был другой день
      parent.update!(date: Time.zone.parse("2026-06-02 22:00:00"))
      child2.reload
      expect(child2.date).to eq(Time.zone.parse("2026-06-04 22:00:00"))
    end

    it "handles negative time delta" do
      # 10:00 → 06:00, дельта -4 часа
      parent.update!(date: Time.zone.parse("2026-06-02 06:00:00"))
      child1.reload
      expect(child1.date).to eq(Time.zone.parse("2026-06-02 06:00:00"))
    end

    it "does not sync when nothing changed" do
      expect { parent.update!(name: parent.name) }.not_to change { child1.reload.attributes }
    end

    it "does not sync parent_id" do
      other_parent = create(:task)
      parent.update!(parent_id: other_parent.id)
      child1.reload
      expect(child1.parent_id).to eq(parent.id)
    end
  end
end
