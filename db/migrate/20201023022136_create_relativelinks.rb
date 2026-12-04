class CreateRelativelinks < ActiveRecord::Migration[5.2]
  def change
    create_table :relativelinks do |t|
      t.string :name
      t.string :url
      t.text :remarks
      t.integer :order
      t.integer :work_id
      t.integer :participant_id

      t.timestamps
    end
  end
end
