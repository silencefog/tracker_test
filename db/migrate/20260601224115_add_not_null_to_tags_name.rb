class AddNotNullToTagsName < ActiveRecord::Migration[8.1]
  def change
    change_column_null :tags, :name, false
  end
end
