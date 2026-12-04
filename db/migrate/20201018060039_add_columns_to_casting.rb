class AddColumnsToCasting < ActiveRecord::Migration[5.2]
  def change
    add_column :castings, :temp_actor_name, :string
  end
end
