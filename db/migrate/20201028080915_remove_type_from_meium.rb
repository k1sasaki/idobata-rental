class RemoveTypeFromMeium < ActiveRecord::Migration[5.2]
  def change
    remove_column :media, :type, :string
    remove_column :media, :kind, :string
  end
end
