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
end
