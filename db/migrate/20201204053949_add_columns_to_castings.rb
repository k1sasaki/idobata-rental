class AddColumnsToCastings < ActiveRecord::Migration[5.2]
  def change
    add_column :castings, :work_order, :integer
  end
end
