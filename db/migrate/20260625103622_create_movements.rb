class CreateMovements < ActiveRecord::Migration[7.1]
  def change
    create_table :movements do |t|
      t.references :work, null: false, foreign_key: true
      t.string :title
      t.integer :position

      t.timestamps
    end
  end
end
