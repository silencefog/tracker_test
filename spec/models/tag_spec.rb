require 'rails_helper'

RSpec.describe Tag, type: :model do
  describe 'associations' do
    it { is_expected.to have_and_belong_to_many(:tasks) }
  end

  describe 'DB schema' do
    it { is_expected.to have_db_column(:name).of_type(:string) }
    it { is_expected.to have_db_column(:immutable).of_type(:boolean).with_options(default: false, null: false) }
    it { is_expected.to have_db_column(:created_at).of_type(:datetime).with_options(null: false) }
    it { is_expected.to have_db_column(:updated_at).of_type(:datetime).with_options(null: false) }
  end

  describe "validations" do
    subject { build(:tag) }

    it { is_expected.to validate_presence_of(:name) }
  end

  describe "basic CRUD" do
    it "creates a tag with valid attributes" do
      expect { create(:tag, name: "ruby") }.to change(Tag, :count).by(1)
    end

    it "updates a tag" do
      tag = create(:tag, name: "old name")
      expect { tag.update!(name: "new name") }
        .to change { tag.reload.name }.from("Old name").to("New name")
    end

    it "destroys a tag" do
      tag = create(:tag)
      expect { tag.destroy! }.to change(Tag, :count).by(-1)
    end

    it "has default value for immutable" do
      tag = create(:tag, name: "test")
      expect(tag.immutable).to eq(false)
    end
  end

  # ========== Has and Belongs to Many поведение ==========
  describe "habtm relationship" do
    let(:tag) { create(:tag) }

    it "appends tasks with <<" do
      tasks = create_list(:task, 3)
      tag.tasks << tasks
      expect(tag.tasks.count).to eq(3)
      expect(tag.task_ids).to match_array(tasks.map(&:id))
    end

    it "appends a single task" do
      task = create(:task)
      tag.tasks << task
      expect(tag.tasks).to include(task)
    end

    it "assigns task_ids with =" do
      tasks = create_list(:task, 2)
      tag.task_ids = tasks.map(&:id)
      expect(tag.tasks).to match_array(tasks)
    end

    it "clears all associations" do
      tag = create(:tag, :with_tasks, tasks_count: 2)
      tag.task_ids = []
      expect(tag.tasks).to be_empty
    end

    it "can be built with nested factory" do
      tag = create(:tag, :with_tasks, tasks_count: 2)
      expect(tag.tasks.count).to eq(2)
      expect(tag.tasks.first).to be_a(Task)
    end
  end

  # ========== Удаление и зависимость соединительной таблицы ==========
  describe "join table cleanup on destroy" do
    let!(:tag) { create(:tag, :with_tasks, tasks_count: 2) }
    let(:task_ids) { tag.task_ids }

    it "removes all associations from the join table" do
      expect { tag.destroy! }.to change { tag.tasks.count }.from(2).to(0)
    end

    it "keeps associated tasks in database" do
      ids = task_ids
      tag.destroy!
      expect(Task.where(id: ids).count).to eq(2)
    end

    it "associated tasks no longer reference the destroyed tag" do
      tag.destroy!
      task_ids.each do |task_id|
        task = Task.find(task_id)
        expect(task.tag_ids).not_to include(tag.id)
      end
    end

    it "handles empty association on destroy" do
      empty_tag = create(:tag)
      expect { empty_tag.destroy! }.not_to raise_error
    end
  end

  # ========== Колбэк before_update ==========
  describe "before_update callback" do
    let(:immutable_tag) { create(:tag, :immutable, name: "original") }

    it "prevents updating name" do
      result = immutable_tag.update(name: "changed")
      expect(result).to eq(false)
      expect(immutable_tag.reload.name).to eq("Original")
    end

    it "adds error message on update attempt" do
      immutable_tag.update(name: "changed")
      expect(immutable_tag.errors[:base]).to include("Cannot update immutable tag")
    end

    it "prevents update! and raises error" do
      expect { immutable_tag.update!(name: "changed") }
        .to raise_error(ActiveRecord::RecordNotSaved)
    end

    it "allows updating mutable tag" do
      mutable_tag = create(:tag, immutable: false, name: "original")
      expect(mutable_tag.update(name: "changed")).to eq(true)
      expect(mutable_tag.reload.name).to eq("Changed")
    end

    it "does not add error when updating mutable tag" do
      mutable_tag = create(:tag, immutable: false, name: "original")
      mutable_tag.update(name: "changed")
      expect(mutable_tag.errors[:base]).to be_empty
    end
  end

  # ========== Колбэк before_destroy ==========
  describe "before_destroy callback" do
    let!(:immutable_tag) { create(:tag, :immutable) }

    it "prevents destroying immutable tag" do
      result = immutable_tag.destroy
      expect(result).to eq(false)
      expect(Tag.exists?(immutable_tag.id)).to eq(true)
    end

    it "adds error message on destroy attempt" do
      immutable_tag.destroy
      expect(immutable_tag.errors[:base]).to include("Cannot delete immutable tag")
    end

    it "prevents destroy! and raises error" do
      expect { immutable_tag.destroy! }
        .to raise_error(ActiveRecord::RecordNotDestroyed)
    end

    it "allows destroying mutable tag" do
      mutable_tag = create(:tag, immutable: false)
      expect { mutable_tag.destroy! }.to change(Tag, :count).by(-1)
    end
  end

  # ========== Колбэк normalize_name ==========
  describe "before_save :normalize_name" do
    it "strips leading whitespace" do
      tag = create(:tag, name: "  ruby")
      expect(tag.name).to eq("Ruby")
    end

    it "strips trailing whitespace" do
      tag = create(:tag, name: "ruby  ")
      expect(tag.name).to eq("Ruby")
    end

    it "collapses multiple spaces into one" do
      tag = create(:tag, name: "ruby   on   rails")
      expect(tag.name).to eq("Ruby on rails")
    end

    it "capitalizes first letter" do
      tag = create(:tag, name: "ruby")
      expect(tag.name).to eq("Ruby")
    end

    it "preserves original case of remaining letters" do
      tag = create(:tag, name: "ruby ON rails")
      expect(tag.name).to eq("Ruby ON rails")
    end

    it "capitalizes first cyrillic letter" do
      tag = create(:tag, name: "руби")
      expect(tag.name).to eq("Руби")
    end

    it "handles cyrillic with spaces" do
      tag = create(:tag, name: "  руби на рельсах  ")
      expect(tag.name).to eq("Руби на рельсах")
    end

    it "preserves cyrillic mixed case" do
      tag = create(:tag, name: "руби НА рельсах")
      expect(tag.name).to eq("Руби НА рельсах")
    end

    it "handles already capitalized name" do
      tag = create(:tag, name: "Ruby")
      expect(tag.name).to eq("Ruby")
    end

    it "normalizes on update" do
      tag = create(:tag, name: "ruby", immutable: false)
      tag.update!(name: "  updated name  ")
      expect(tag.reload.name).to eq("Updated name")
    end

    it "handles single-character name" do
      tag = create(:tag, name: "a")
      expect(tag.name).to eq("A")
    end

    it "handles single cyrillic character" do
      tag = create(:tag, name: "я")
      expect(tag.name).to eq("Я")
    end

    it "does not raise error when name is nil (validations catch it)" do
      tag = build(:tag, name: nil)
      tag.valid?
      expect(tag.errors[:name]).to include("can't be blank")
    end
  end
end
