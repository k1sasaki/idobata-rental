class AddColumnsToRekord < ActiveRecord::Migration[5.2]
  def change
    add_column :rekords, :medium_id, :integer
    add_column :rekords, :temp_medium_name, :string
  end
end
