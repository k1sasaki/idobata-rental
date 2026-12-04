class CreateRekords < ActiveRecord::Migration[5.2]
  def change
    create_table :rekords do |t|
      t.integer :position
      t.string :language
      t.string :super_language
      t.integer :play_time
      t.string :density
      t.integer :work_id

      t.timestamps
    end
  end
end
