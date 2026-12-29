class AddMovementRefToRecordings < ActiveRecord::Migration[7.1]
  def change
    add_reference :recordings, :movement, null: false, foreign_key: true
  end
end
