class AddMovementRefToScores < ActiveRecord::Migration[7.1]
  def change
    add_reference :scores, :movement, null: false, foreign_key: true
  end
end
