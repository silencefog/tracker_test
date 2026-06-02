class Task < ApplicationRecord
  STATUSES = %w[new in_progress completed cancelled periodic].freeze
  PERIODIC_TYPES = %w[daily monthly odd even dates].freeze

  belongs_to :parent, class_name: "Task", optional: true
  has_many :children, class_name: "Task", foreign_key: :parent_id, dependent: :destroy

  has_and_belongs_to_many :tags

  validates :name, presence: true
  validates :description, presence: true
  validates :status, presence: true, inclusion: { in: STATUSES }
  validates :date, presence: true
  validates :periodic_type, inclusion: { in: PERIODIC_TYPES }, allow_nil: true
  validates :periodic_number, numericality: { only_integer: true, greater_than: 0 }, allow_nil: true

  before_save :normalize_name
  after_update :sync_to_children, if: :periodic?

  scope :periodic, -> { where.not(periodic_type: nil) }
  scope :non_periodic, -> { where(periodic_type: nil) }

  def periodic?
    periodic_type.present?
  end

  private

  def normalize_name
    return if name.blank?

    self.name = name.strip.gsub(/\s+/, " ").then { |n| n[0].upcase + n[1..] }
  end

  def sync_to_children
    return if children.none?

    changed_attributes = saved_changes.except("id", "created_at", "updated_at", "parent_id", "periodic_type", "periodic_number", "status")

    return if changed_attributes.empty?

    set_clauses = []

    changed_attributes.each do |attr, (old_value, new_value)|
      if attr == "date"
        next if old_value.nil? || new_value.nil?

        time_diff = (new_value.to_time - old_value.to_time).to_i
        next if time_diff == 0

        set_clauses << "date = date + INTERVAL '#{time_diff} seconds'"
      else
        quoted_value = ActiveRecord::Base.connection.quote(new_value)
        set_clauses << "#{attr} = #{quoted_value}"
      end
    end

    return if set_clauses.empty?

    children.update_all(set_clauses.join(", "))
  end
end
