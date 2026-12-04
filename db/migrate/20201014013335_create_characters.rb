class CreateCharacters < ActiveRecord::Migration[5.2]
  def change
    create_table :characters do |t|
      t.integer :order
      t.string :temp_part_name
      t.text :desc
      t.text :nifty_words
      t.string :skill
      t.string :feature

      t.timestamps
    end
  end
end
