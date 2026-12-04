class CreateCastings < ActiveRecord::Migration[5.2]
  def change
    create_table :castings do |t|
      t.integer :order
      t.string :temp_work_name
      t.integer :work_id
      t.integer :character_id
      t.integer :actor_id

      t.timestamps
    end
  end
end
