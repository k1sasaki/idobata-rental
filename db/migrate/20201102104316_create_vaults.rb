class CreateVaults < ActiveRecord::Migration[5.2]
  def change
    create_table :vaults do |t|
      t.string :owner_name
      t.string :pincode
      t.datetime :start_date
      t.datetime :recently_use_date

      t.timestamps
    end
  end
end
