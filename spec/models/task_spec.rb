require 'rails_helper'

RSpec.describe Task, type: :model do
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
    it { is_expected.to validate_presence_of(:date) }
  end

  describe "basic CRUD" do
    it "creates a task with valid attributes" do
      expect { create(:task, name: "new task") }.to change(Task, :count).by(1)
    end

    it "updates a task" do
      task = create(:task, name: "old name")
      expect { task.update!(name: "new name") }
        .to change { task.reload.name }.from("old name").to("new name")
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
      task.destroy!
      expect(Tag.where(id: tag_ids).count).to eq(2)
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
end
