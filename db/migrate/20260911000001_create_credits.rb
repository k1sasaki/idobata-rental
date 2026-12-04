class CreateCredits < ActiveRecord::Migration[5.2]
  def change
    create_table :credits do |t|
      t.references :work, null: false, foreign_key: false
      t.references :participant, null: false, foreign_key: false
      t.string :role, null: false

      t.timestamps
    end
  end
end
