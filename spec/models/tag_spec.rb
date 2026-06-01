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

  describe "basic CRUD" do
    it "creates a tag with valid attributes" do
      expect { create(:tag, name: "ruby") }.to change(Tag, :count).by(1)
    end

    it "updates a tag" do
      tag = create(:tag, name: "old name")
      expect { tag.update!(name: "new name") }
        .to change { tag.reload.name }.from("old name").to("new name")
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
      tag.destroy!
      expect(Task.where(id: task_ids).count).to eq(2)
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
end
