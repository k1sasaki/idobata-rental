class CreateMedia < ActiveRecord::Migration[5.2]
  def change
    create_table :media do |t|
      t.string :identity_name
      t.string :kind
      t.string :type
      t.integer :size
      t.integer :bought_day_id
      t.string :storage_site

      t.timestamps
    end
  end
end
