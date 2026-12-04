class AddColum3ToRekord < ActiveRecord::Migration[5.2]
  def change
    add_column :rekords, :condition, :string
  end
end
