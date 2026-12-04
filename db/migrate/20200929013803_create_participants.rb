class CreateParticipants < ActiveRecord::Migration[5.2]
  def change
    create_table :participants do |t|
      t.string :aka
      t.string :role
      t.text :desc
      t.boolean :deceased
      t.integer :birth_day_id
      t.integer :death_day_id
      t.integer :real_name_id
      t.integer :business_name_id
      t.integer :work_id
      t.integer :actor_id
      t.integer :character_id
      t.integer :director_id
      t.integer :producer_id
      t.integer :distributor_id
      t.integer :author_id
      t.integer :player_id

      t.timestamps
    end
  end
end
