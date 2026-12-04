class CreateThatdays < ActiveRecord::Migration[5.2]
  def change
    create_table :thatdays do |t|
      t.string :certainly
      t.string :use
      t.date :exact_day
      t.integer :year
      t.integer :month
      t.integer :day
      t.integer :years_ago
      t.integer :based_day_id
      t.integer :generation

      t.timestamps
    end
  end
end
