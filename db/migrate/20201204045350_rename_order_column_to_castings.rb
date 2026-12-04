class RenameOrderColumnToCastings < ActiveRecord::Migration[5.2]
  def change
    rename_column :castings, :order, :credit_order
  end
end
