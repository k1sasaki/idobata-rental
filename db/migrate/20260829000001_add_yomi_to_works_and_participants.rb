class AddYomiToWorksAndParticipants < ActiveRecord::Migration[5.2]
  def change
    add_column :works, :yomi, :string
    add_column :participants, :yomi, :string
  end
end
