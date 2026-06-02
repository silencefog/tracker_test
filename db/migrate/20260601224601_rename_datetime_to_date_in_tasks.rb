class RenameDatetimeToDateInTasks < ActiveRecord::Migration[8.1]
  def change
    rename_column :tasks, :datetime, :date
    change_column :tasks, :date, :datetime
    change_column_null :tasks, :date, false
  end
end
