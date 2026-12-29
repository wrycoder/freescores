# frozen_string_literal: true

require 'csv'

namespace :movements do
  desc 'Read-only audit comparing Recording and Score labels per Work before Movement migration'
  task audit: :environment do
    report_path = ENV['CSV_OUT']

    roman_to_int = {
      'I' => 1, 'II' => 2, 'III' => 3, 'IV' => 4, 'V' => 5,
      'VI' => 6, 'VII' => 7, 'VIII' => 8, 'IX' => 9, 'X' => 10,
      'XI' => 11, 'XII' => 12, 'XIII' => 13, 'XIV' => 14, 'XV' => 15,
      'XVI' => 16, 'XVII' => 17, 'XVIII' => 18, 'XIX' => 19, 'XX' => 20
    }.freeze

    parse_label = lambda do |raw|
      str = raw.to_s.unicode_normalize(:nfc).strip
      match = str.match(/\A([IVXLCDM]+)[.):-]?\s*(.*)\z/i)
      numeral_token = match ? match[1].upcase : nil
      position = numeral_token ? roman_to_int[numeral_token] : nil
      body = match ? match[2] : str

      normalized = body
        .gsub(/[’‘`´]/, "'")
        .gsub(/[–—]/, '-')
        .gsub('&', ' and ')
        .gsub(/[^a-z0-9\s]/i, ' ')
        .downcase
        .gsub(/\s+/, ' ')
        .strip

      { raw: str, numeral: numeral_token, position: position, normalized: normalized }
    end

    check_sequence = lambda do |side_name, items, flags|
      positions = items.map { |i| i[:position] }.compact
      return if positions.empty?

      dups = positions.group_by(&:itself).select { |_, v| v.size > 1 }.keys
      flags << "DUPLICATE_NUMERAL(#{side_name}:#{dups.join(',')})" if dups.any?

      sorted = positions.uniq.sort
      expected = (1..sorted.max).to_a
      missing = expected - sorted
      flags << "NUMERAL_GAP(#{side_name}:missing_#{missing.join(',')})" if missing.any?
      flags << "OUT_OF_ORDER(#{side_name})" if positions != positions.sort
    end

    flagged_works = 0
    rows_for_csv = []

    Work.includes(:recordings, :scores).find_each do |work|
      recs = work.recordings.map { |r| parse_label.call(r.label) }
      scores = work.scores.map { |s| parse_label.call(s.label) }

      flags = []
      flags << "COUNT_MISMATCH(rec=#{recs.size},score=#{scores.size})" if recs.size != scores.size

      check_sequence.call('rec', recs, flags)
      check_sequence.call('score', scores, flags)

      rec_by_key = recs.group_by { |i| i[:position] || "label:#{i[:normalized]}" }
      score_by_key = scores.group_by { |i| i[:position] || "label:#{i[:normalized]}" }
      all_keys = (rec_by_key.keys | score_by_key.keys)

      diffs = []
      all_keys.each do |key|
        r_list = rec_by_key.fetch(key, [])
        s_list = score_by_key.fetch(key, [])

        if r_list.empty? || s_list.empty?
          flags << "MISSING_SIDE(#{key})"
          diffs << "key=#{key} rec=#{r_list.map { |x| x[:raw] }.inspect} score=#{s_list.map { |x| x[:raw] }.inspect}"
          next
        end

        r_norms = r_list.map { |x| x[:normalized] }.uniq
        s_norms = s_list.map { |x| x[:normalized] }.uniq
        if r_norms != s_norms
          flags << "EXACT_DIFF(#{key})"
          diffs << "key=#{key} rec=#{r_list.map { |x| x[:raw] }.inspect} score=#{s_list.map { |x| x[:raw] }.inspect}"
        end
      end

      next if flags.empty?

      flagged_works += 1
      work_name = work.try(:title) || work.try(:name) || '(no title col)'
      puts "[WORK #{work.id}] #{work_name}"
      puts "  Flags: #{flags.uniq.join(', ')}"
      diffs.each { |d| puts "  Diff:  #{d}" }

      rows_for_csv << [work.id, work_name, flags.uniq.join(' | '), diffs.join(' || ')]
    end

    puts "\nAudit complete. Flagged works: #{flagged_works}"

    if report_path
      CSV.open(report_path, 'w') do |csv|
        csv << %w[work_id work_title flags diffs]
        rows_for_csv.each { |r| csv << r }
      end
      puts "Wrote CSV report to #{report_path}"
    end
  end
end
