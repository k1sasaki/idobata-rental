class ChangeDataRecentlyUseDateToUser < ActiveRecord::Migration[5.2]
  def change
    change_column :users, :recently_use_date, :datetime

  end
end
