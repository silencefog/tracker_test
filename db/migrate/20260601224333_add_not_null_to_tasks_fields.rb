class AddNotNullToTasksFields < ActiveRecord::Migration[8.1]
  def change
    change_column_null :tasks, :name, false
    change_column_null :tasks, :description, false
    change_column_null :tasks, :status, false
  end
end
