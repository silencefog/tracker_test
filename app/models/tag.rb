class Tag < ApplicationRecord
  has_and_belongs_to_many :tasks

  validates :name, presence: true
  validates :immutable, inclusion: { in: [ true, false ] }

  before_update :prevent_update_if_immutable
  before_destroy :prevent_destroy_if_immutable

  private

  def prevent_update_if_immutable
    return unless immutable?

    errors.add(:base, "Cannot update immutable tag")
    throw :abort
  end

  def prevent_destroy_if_immutable
    return unless immutable?

    errors.add(:base, "Cannot delete immutable tag")
    throw :abort
  end
end
