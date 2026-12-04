class AddColumnsToVault < ActiveRecord::Migration[5.2]
  def change
    add_column :vaults, :genres, :text
  end
end
