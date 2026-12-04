class CreateWorks < ActiveRecord::Migration[5.2]
  def change
    create_table :works do |t|
      t.string :aka
      t.boolean :is_japanese
      t.string :original_title
      t.string :identifier
      t.string :sub_title
      t.integer :release_date_id
      t.text :tags

      t.timestamps
    end
  end
end
