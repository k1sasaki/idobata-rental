class AddColumToMedium < ActiveRecord::Migration[5.2]
  def change
    add_column :media, :medium_type, :string
    add_column :media, :medium_kind, :string
  end
end
