class RemoveUnusedColumnsFromParticipants < ActiveRecord::Migration[5.2]
  def change
    remove_column :participants, :character_id, :integer
    remove_column :participants, :director_id, :integer
    remove_column :participants, :producer_id, :integer
    remove_column :participants, :distributor_id, :integer
    remove_column :participants, :author_id, :integer
    remove_column :participants, :player_id, :integer
    remove_column :participants, :role, :string
  end
end
