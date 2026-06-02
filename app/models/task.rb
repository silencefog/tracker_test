class Task < ApplicationRecord
  STATUSES = %w[new in_progress completed cancelled].freeze

  has_and_belongs_to_many :tags

  validates :name, presence: true
  validates :description, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :date, presence: true

  before_save :normalize_name

  private

  def normalize_name
    return if name.blank?

    self.name = name.strip.gsub(/\s+/, " ").then { |n| n[0].upcase + n[1..] }
  end
end
