class Tag < ApplicationRecord
  has_and_belongs_to_many :tasks

  validates :immutable, inclusion: { in: [ true, false ] }
end
