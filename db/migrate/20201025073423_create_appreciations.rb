class CreateAppreciations < ActiveRecord::Migration[5.2]
  def change
    create_table :appreciations do |t|
      t.string :means
      t.integer :saw_day_id
      t.integer :evaluation
      t.text :memo
      t.integer :work_id
      t.integer :user_id

      t.timestamps
    end
  end
end
