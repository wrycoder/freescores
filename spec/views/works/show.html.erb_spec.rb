require 'rails_helper'

RSpec.describe "works/show.html.erb", type: :view do
  let!(:genre) { create(:genre) }
  let!(:piano) { create(:instrument, name: "piano", rank: 550, family: "keyboard") }
  let!(:flute) { create(:instrument, name: "flute", rank: 500, family: "woodwind") }

  around do |example|
    define_environment
    example.run
  ensure
    clear_environment
  end

  def stub_logged_in(value)
    allow(view).to receive(:logged_in?).and_return(value)
  end

  def build_work(instruments:, **attrs)
    build(:work, genre: genre, **attrs).tap do |w|
      w.parts.clear
      w.add_instruments(instruments)
      w.save!
    end
  end

  it "shows the instruments and revision" do
    work_1 = build_work(instruments: { piano => 1, flute => 1 })
    assign(:work, work_1)
    render
    expect(rendered).to match(/flute and piano/)
    expect(rendered).not_to match(/Revised/)

    work_2 = build_work(
      instruments: { flute => 1 },
      composed_in: 1996,
      revised_in: 2018
    )
    assign(:work, work_2)
    render
    expect(rendered).to match(/flute/)
    expect(rendered).to match(/Revised/)
  end

  it "shows links to score and mp3, as well as ascap logo" do
    work = build_work(instruments: { piano => 1 }, ascap: true)
    movement = create(:movement, work: work, title: "I. Allegro", position: 1)
    slug = work.title.gsub(' ', '_')

    movement.scores.create!(
      file_name: "#{slug}.pdf",
      label: "Score for #{work.title}"
    )
    movement.recordings.create!(
      file_name: "#{slug}.mp3",
      label: "Recording of #{work.title}"
    )

    assign(:work, work)
    render

    expect(rendered).to match(%r{recordings/mp3/#{Regexp.escape(slug)}\.pdf})
    expect(rendered).to match(%r{recordings/mp3/#{Regexp.escape(slug)}\.mp3})
    expect(rendered).to match(/ASCAP-small/)
  end

  it "displays movements in position order with recordings and scores grouped" do
    work = build_work(instruments: { piano => 1, flute => 1 })

    m2 = create(:movement, work: work, title: "II. French Toast", position: 2)
    m1 = create(:movement, work: work, title: "I. Orange Juice", position: 1)
    m3 = create(:movement, work: work, title: "III. Eggs & Bacon", position: 3)

    m2.scores.create!(file_name: "french_toast.pdf", label: "II. French Toast")
    m1.scores.create!(file_name: "sowash_juice.pdf", label: "I. Orange Juice")
    m3.scores.create!(file_name: "eggs_bacon.pdf", label: "III. Eggs & Bacon")

    m1.recordings.create!(file_name: "sowash_juice.mp3", label: "I. Orange Juice")
    m2.recordings.create!(file_name: "french_toast.mp3", label: "II. French Toast")
    m3.recordings.create!(file_name: "eggs_bacon.mp3", label: "III. Eggs & Bacon")

    assign(:work, work)
    render

    page = Nokogiri::HTML(rendered)
    score_hrefs = page.css("a[href$='.pdf']").map { |a| a["href"] }
    mp3_hrefs   = page.css("a[href$='.mp3']").map { |a| a["href"] }
    expect(score_hrefs.size).to eq(3)
    expect(mp3_hrefs.size).to eq(3)

    expect(score_hrefs.map { |h| File.basename(h) })
      .to eq(%w[sowash_juice.pdf french_toast.pdf eggs_bacon.pdf])
    expect(mp3_hrefs.map { |h| File.basename(h) })
      .to eq(%w[sowash_juice.mp3 french_toast.mp3 eggs_bacon.mp3])
  end

  it "shows each movement title once with its recording and score links on the same line" do
    work = build_work(instruments: { piano => 1, flute => 1 })

    m2 = create(:movement, work: work, title: "II. French Toast", position: 2)
    m1 = create(:movement, work: work, title: "I. Orange Juice", position: 1)

    m1.recordings.create!(file_name: "sowash_juice.mp3", label: "I. Orange Juice")
    m1.scores.create!(file_name: "sowash_juice.pdf", label: "I. Orange Juice")
    m2.recordings.create!(file_name: "french_toast.mp3", label: "II. French Toast")
    m2.scores.create!(file_name: "french_toast.pdf", label: "II. French Toast")

    assign(:work, work)
    render

    page = Nokogiri::HTML(rendered)
    rows = page.css(".movement-row")
    expect(rows.size).to eq(2)

    [m1, m2].each_with_index do |movement, idx|
      # Title appears only once on the entire visible page
      doc = Nokogiri::HTML(rendered)
      visible_matches = doc.xpath("//text()").count do |node|
        node.parent.name != "a" && node.text.include?(movement.title)
      end
      expect(visible_matches).to eq(1)

      row = rows[idx]
      row_html = row.to_html
      title_pos = row_html.index(movement.title)
      mp3_link = row.at_css("a[href$='.mp3']")
      pdf_link = row.at_css("a[href$='.pdf']")

      expect(mp3_link).not_to be_nil
      expect(pdf_link).not_to be_nil
      expect(row_html.index(mp3_link["href"])).to be > title_pos
      expect(row_html.index(pdf_link["href"])).to be > title_pos
    end
  end

  it "encourages 1-to-1 by hiding Add Recording and Add Score once present" do
    stub_logged_in(true)
    work = build_work(instruments: { piano => 1, flute => 1 })

    complete = create(:movement, work: work, title: "I. Complete", position: 1)
    complete.recordings.create!(file_name: "complete.mp3", label: "Complete")
    complete.scores.create!(file_name: "complete.pdf", label: "Complete")

    needs_score = create(:movement, work: work, title: "II. Needs Score", position: 2)
    needs_score.recordings.create!(file_name: "partial.mp3", label: "Partial")

    empty = create(:movement, work: work, title: "III. Empty", position: 3)

    assign(:work, work)
    render

    page = Nokogiri::HTML(rendered)
    rows = page.css(".movement-row")
    expect(rows.size).to eq(3)

    expect(rows[0].at_css("form[action='#{new_movement_recording_path(complete)}']")).to be_nil
    expect(rows[0].at_css("form[action='#{new_movement_score_path(complete)}']")).to be_nil

    expect(rows[1].at_css("form[action='#{new_movement_recording_path(needs_score)}']")).to be_nil
    expect(rows[1].at_css("form[action='#{new_movement_score_path(needs_score)}']")).not_to be_nil

    expect(rows[2].at_css("form[action='#{new_movement_recording_path(empty)}']")).not_to be_nil
    expect(rows[2].at_css("form[action='#{new_movement_score_path(empty)}']")).not_to be_nil
  end

  it "still hides Add Recording if a movement already has multiple recordings" do
    stub_logged_in(true)
    work = build_work(instruments: { piano => 1 })

    legacy = create(:movement, work: work, title: "I. Legacy", position: 1)
    legacy.recordings.create!(file_name: "take1.mp3", label: "Take 1")
    legacy.recordings.create!(file_name: "take2.mp3", label: "Take 2")

    assign(:work, work)
    render

    page = Nokogiri::HTML(rendered)
    row = page.at_css(".movement-row")

    expect(row.at_css("form[action='#{new_movement_recording_path(legacy)}']")).to be_nil
    expect(row.css("a[href$='.mp3']").size).to eq(2)
  end

  it "renders an Add Movement control for admins" do
    stub_logged_in(true)
    work = build_work(instruments: { piano => 1 })
    create(:movement, work: work, title: "I. Allegro", position: 1)

    assign(:work, work)
    render

    page = Nokogiri::HTML(rendered)
    add_movement_form = page.at_css("form[action='#{new_work_movement_path(work)}']")
    add_movement_link = page.at_css("a[href='#{new_work_movement_path(work)}']")
    submit = add_movement_form&.at_css("input[type='submit'][value='Add Movement']")

    expect(submit || add_movement_link).not_to be_nil

  end

  it "renders Move Up and Move Down forms inside each movement row for admins" do
    stub_logged_in(true)
    work = build_work(instruments: { piano => 1, flute => 1 })

    m1 = create(:movement, work: work, title: "I. Allegro", position: 1)
    m2 = create(:movement, work: work, title: "II. Andante", position: 2)

    assign(:work, work)
    render

    page = Nokogiri::HTML(rendered)
    rows = page.css(".movement-row")
    expect(rows.size).to eq(2)

    [m1, m2].each_with_index do |movement, idx|
      row = rows[idx]

      up_form = row.at_css("form[action='#{move_up_movement_path(movement)}']")
      down_form = row.at_css("form[action='#{move_down_movement_path(movement)}']")

      expect(up_form).not_to be_nil, "expected Move Up form for #{movement.title}"
      expect(up_form.at_css("input[name='_method'][value='patch']")).not_to be_nil
      expect(up_form.at_css("input[type='submit'][value='Move Up']")).not_to be_nil

      expect(down_form).not_to be_nil, "expected Move Down form for #{movement.title}"
      expect(down_form.at_css("input[name='_method'][value='patch']")).not_to be_nil
      expect(down_form.at_css("input[type='submit'][value='Move Down']")).not_to be_nil
    end
  end

  it "disables Move Up on the first movement and Move Down on the last movement" do
    stub_logged_in(true)
    work = build_work(instruments: { piano => 1, flute => 1 })

    m1 = create(:movement, work: work, title: "I. Allegro", position: 1)
    m2 = create(:movement, work: work, title: "II. Andante", position: 2)
    m3 = create(:movement, work: work, title: "III. Rondo", position: 3)

    assign(:work, work)
    render

    page = Nokogiri::HTML(rendered)
    rows = page.css(".movement-row")
    expect(rows.size).to eq(3)

    # First movement: Move Up disabled, Move Down enabled
    first_up = rows[0].at_css("form[action='#{move_up_movement_path(m1)}'] input[type='submit']")
    expect(first_up).not_to be_nil
    expect(first_up["disabled"]).to be_present
    first_down = rows[0].at_css("form[action='#{move_down_movement_path(m1)}'] input[type='submit']")
    expect(first_down).not_to be_nil
    expect(first_down["disabled"]).to be_nil

    # Middle movement: both enabled
    mid_up = rows[1].at_css("form[action='#{move_up_movement_path(m2)}'] input[type='submit']")
    mid_down = rows[1].at_css("form[action='#{move_down_movement_path(m2)}'] input[type='submit']")
    expect(mid_up["disabled"]).to be_nil
    expect(mid_down["disabled"]).to be_nil

    # Last movement: Move Up enabled, Move Down disabled
    last_up = rows[2].at_css("form[action='#{move_up_movement_path(m3)}'] input[type='submit']")
    last_down = rows[2].at_css("form[action='#{move_down_movement_path(m3)}'] input[type='submit']")
    expect(last_up["disabled"]).to be_nil
    expect(last_down["disabled"]).to be_present
  end

  it "hides Add Movement and reorder controls when logged out" do
    stub_logged_in(false)
    work = build_work(instruments: { piano => 1 })
    create(:movement, work: work, title: "I. Solo", position: 1)

    assign(:work, work)
    render

    expect(rendered).not_to include("Add Movement")
    expect(rendered).not_to include("Add Recording")
    expect(rendered).not_to include("Add Score")
    expect(rendered).not_to match(/Move (Up|Down)|Reorder/i)
  end
end
