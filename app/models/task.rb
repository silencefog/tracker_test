class Task < ApplicationRecord
  has_and_belongs_to_many :tags

  validates :name, presence: true
  validates :description, presence: true
  validates :status, presence: true
  validates :date, presence: true
end
