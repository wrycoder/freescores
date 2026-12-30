# frozen_string_literal: true

class EnforceMovementNotNullOnScoresAndRecordings < ActiveRecord::Migration[7.1]
  def up
    # Guard against accidental migration runs if any unmapped rows remain
    null_recordings = select_value('SELECT COUNT(*) FROM recordings WHERE movement_id IS NULL').to_i
    null_scores = select_value('SELECT COUNT(*) FROM scores WHERE movement_id IS NULL').to_i

    if null_recordings.positive? || null_scores.positive?
      raise ActiveRecord::IrreversibleMigration,
            "Cannot enforce NOT NULL: #{null_recordings} recordings and #{null_scores} scores have NULL movement_id."
    end

    change_column_null :recordings, :movement_id, false
    change_column_null :scores, :movement_id, false
  end

  def down
    change_column_null :recordings, :movement_id, true
    change_column_null :scores, :movement_id, true
  end
end
