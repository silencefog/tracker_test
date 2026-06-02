class AddPeriodicAndParentToTasks < ActiveRecord::Migration[8.1]
  def change
    change_table :tasks do |t|
      t.string :periodic_type
      t.integer :periodic_number
      t.bigint :parent_id
    end

    add_index :tasks, :parent_id
    add_foreign_key :tasks, :tasks, column: :parent_id
  end
end
