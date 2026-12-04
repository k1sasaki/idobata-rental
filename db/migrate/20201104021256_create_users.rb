class CreateUsers < ActiveRecord::Migration[5.2]
  def change
    create_table :users do |t|
      t.string :kind
      t.string :name
      t.string :mail
      t.string :pincode
      t.date :recently_use_date

      t.timestamps
    end
  end
end
