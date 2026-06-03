require "rails_helper"

RSpec.describe PeriodicTaskGenerator do
  let(:date_from) { Time.zone.parse("2026-11-01") }
  let(:date_to) { Time.zone.parse("2026-11-30") }

  describe "#generate! — daily" do
    let(:parent) { create(:task, :periodic, date: Time.zone.parse("2026-10-15 10:00:00"), periodic_number: 3) }

    it "creates children every 3 days from parent date when no children exist" do
      expect {
        described_class.new(parent, date_from: date_from, date_to: date_to).generate!
      }.to change { parent.children.count }.by(10) # каждые 3 дня в ноябре
    end

    it "creates next child after last existing child" do
      create(:task, parent: parent, date: Time.zone.parse("2026-11-07 10:00:00"))
      expect {
        described_class.new(parent, date_from: date_from, date_to: date_to).generate!
      }.to change { parent.children.count }.by(7) # с 10 ноября каждые 3 дня
    end
  end

  describe "#generate! — monthly" do
    let(:parent) { create(:task, :monthly, date: Time.zone.parse("2026-10-15 10:00:00"), periodic_number: 15) }

    it "creates children on specified day each month" do
      expect {
        described_class.new(parent, date_from: date_from, date_to: date_to).generate!
      }.to change { parent.children.count }.by(1) # 15 ноября
    end

    it "does not create duplicate for existing child" do
      create(:task, parent: parent, date: Time.zone.parse("2026-11-15 10:00:00"))
      expect {
        described_class.new(parent, date_from: date_from, date_to: date_to).generate!
      }.not_to change(Task, :count)
    end
  end

  describe "#generate! — even" do
    let(:parent) { create(:task, :even, date: Time.zone.parse("2026-11-01 10:00:00"), periodic_number: nil) }

    it "creates children on even days" do
      expect {
        described_class.new(parent, date_from: date_from, date_to: date_to).generate!
      }.to change { parent.children.count }.by(15) # чётные дни ноября
    end
  end

  describe "#generate! — odd" do
    let(:parent) { create(:task, :odd, date: Time.zone.parse("2026-11-01 10:00:00"), periodic_number: nil) }

    it "creates children on odd days" do
      expect {
        described_class.new(parent, date_from: date_from, date_to: date_to).generate!
      }.to change { parent.children.count }.by(15) # нечётные дни ноября
    end
  end

  describe "#generate! — dates type" do
    let!(:parent) { create(:task, :dates, date: Time.zone.parse("2026-11-01 10:00:00"), periodic_number: nil) }

    it "skips generation for dates type" do
      expect {
        described_class.new(parent, date_from: date_from, date_to: date_to).generate!
      }.not_to change(Task, :count)
    end
  end

  describe "#generate! — cancelled parent" do
    let!(:parent) { create(:task, :periodic, status: "cancelled", date: Time.zone.parse("2026-10-15 10:00:00")) }

    it "does not generate children for cancelled tasks" do
      expect {
        described_class.new(parent, date_from: date_from, date_to: date_to).generate!
      }.not_to change(Task, :count)
    end
  end
end
