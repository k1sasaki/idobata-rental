class AddColum2ToRekord < ActiveRecord::Migration[5.2]
  def change
    add_column :rekords, :rekorded_day_id, :integer
  end
end
