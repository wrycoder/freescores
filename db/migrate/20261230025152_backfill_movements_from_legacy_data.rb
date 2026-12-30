# frozen_string_literal: true

require 'yaml'

class BackfillMovementsFromLegacyData < ActiveRecord::Migration[6.1]
  class Work < ActiveRecord::Base
    self.table_name = 'works'
  end

  class Movement < ActiveRecord::Base
    self.table_name = 'movements'
  end

  class Recording < ActiveRecord::Base
    self.table_name = 'recordings'
  end

  class Score < ActiveRecord::Base
    self.table_name = 'scores'
  end

  ROMAN_MAP = {
    'I' => 1, 'II' => 2, 'III' => 3, 'IV' => 4, 'V' => 5,
    'VI' => 6, 'VII' => 7, 'VIII' => 8, 'IX' => 9, 'X' => 10,
    'XI' => 11, 'XII' => 12, 'XIII' => 13, 'XIV' => 14, 'XV' => 15,
    'XVI' => 16, 'XVII' => 17, 'XVIII' => 18, 'XIX' => 19, 'XX' => 20
  }.freeze

  ALIAS_FILE = Rails.root.join('db/migrate/movement_aliases.yml').freeze
  BLANK_MOVEMENT_TITLE = 'Uncategorized'.freeze
  BLANK_MOVEMENT_KEY = 'uncategorized'.freeze

  def up
    Recording.reset_column_information
    Score.reset_column_information
    Movement.reset_column_information

    aliases = load_aliases

    say_with_time 'Backfilling movements from recordings and scores' do
      Work.find_each do |work|
        movements_by_key = Movement.where(work_id: work.id).index_by { |m| normalize_label(m.title) }

        Recording.where(work_id: work.id, movement_id: nil).find_each do |recording|
          movement = find_or_create_movement!(work, recording.label, movements_by_key, aliases)
          recording.update_columns(movement_id: movement.id)
        end

        Score.where(work_id: work.id, movement_id: nil).find_each do |score|
          movement = find_or_create_movement!(work, score.label, movements_by_key, aliases)
          score.update_columns(movement_id: movement.id)
        end
      end
    end
  end

  def down
    raise ActiveRecord::IrreversibleMigration,
          'Restore from your SQLite .backup snapshot instead of deleting Movements.'
  end

  private

  def load_aliases
    empty = { by_work_id: {}, global: {} }
    return empty unless File.exist?(ALIAS_FILE)

    raw = YAML.safe_load_file(ALIAS_FILE, permitted_classes: [], aliases: false) || {}

    by_work_id = {}
    (raw['by_work_id'] || {}).each do |work_id, mapping|
      next unless mapping.is_a?(Hash)

      by_work_id[work_id.to_i] = normalize_alias_hash(mapping)
    end

    global = normalize_alias_hash(raw['global'] || {})

    { by_work_id: by_work_id, global: global }
  end

  def normalize_alias_hash(mapping)
    mapping.each_with_object({}) do |(k, v), acc|
      key = normalize_label(k)
      val = v.to_s.unicode_normalize(:nfc).strip
      acc[key] = val unless key.empty? || val.empty?
    end
  end

  def find_or_create_movement!(work, raw_label, movements_by_key, aliases)
    cleaned = raw_label.to_s.unicode_normalize(:nfc).strip

    if cleaned.empty?
      key = BLANK_MOVEMENT_KEY
      canonical_title = BLANK_MOVEMENT_TITLE
      canonical_key = BLANK_MOVEMENT_KEY
    else
      key = normalize_label(cleaned)

      canonical_title =
        aliases[:by_work_id].dig(work.id, key) ||
        aliases[:global][key] ||
        cleaned
      canonical_key = normalize_label(canonical_title)
    end

    return movements_by_key[canonical_key] if movements_by_key.key?(canonical_key)

    movement = Movement.create!(
      work_id: work.id,
      title: canonical_title,
      position: key == BLANK_MOVEMENT_KEY ? nil : extract_position(canonical_title)
    )
    movements_by_key[canonical_key] = movement
    movements_by_key[key] = movement if key != canonical_key
    movement
  end

  def normalize_label(label)
    label.to_s.unicode_normalize(:nfc)
         .gsub(/[’‘`´]/, "'")
         .gsub(/[–—]/, '-')
         .gsub('&', ' and ')
         .gsub(/\s+/, ' ')
         .strip
         .downcase
  end

  def extract_position(label)
    match = label.to_s.strip.match(/\A([IVXLCDM]+)[.):-]?\s*/i)
    match ? ROMAN_MAP[match[1].upcase] : nil
  end
end
