class RenameCelledToSoldInMedia < ActiveRecord::Migration[5.2]
  def up
    execute "UPDATE media SET medium_kind = 'SOLD' WHERE medium_kind = 'CELLED'"
  end

  def down
    execute "UPDATE media SET medium_kind = 'CELLED' WHERE medium_kind = 'SOLD'"
  end
end
