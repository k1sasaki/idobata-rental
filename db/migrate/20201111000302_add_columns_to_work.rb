class AddColumnsToWork < ActiveRecord::Migration[5.2]
  def change
    add_column :works, :series_name, :string
    add_column :works, :series_serial, :string
  end
end
