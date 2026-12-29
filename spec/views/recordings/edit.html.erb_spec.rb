require 'rails_helper'

RSpec.describe "recordings/edit.html.erb", type: :view do
  let(:genre) { create(:genre) }
  let(:piano) { create(:instrument, name: "piano", rank: 550, family: "keyboard") }
  let(:flute) { create(:instrument, name: "flute", rank: 500, family: "woodwind") }
  let(:work) do
    build(:work, genre: genre).tap do |w|
      w.add_instruments({ piano => 1, flute => 1 })
      w.save!
    end
  end
  let(:movement) { create(:movement, work: work, title: "I. Allegro", position: 1) }

  it "shows selected fields" do
    assign(:work, work)
    assign(:movement, movement)
    assign(:recording, movement.recordings.new)

    render

    expect(rendered).to match(/Add a recording of #{Regexp.escape(movement.title)}/)
    page = Nokogiri::HTML(rendered)
    input_form = page.at_xpath("//form[@class='add-associated-file']")
    expect(input_form).not_to be_nil
    expect(input_form["method"]).to match(/^post$/i)
    expect(input_form["action"]).to match(/#{Regexp.escape(movement_recordings_path(movement))}/)
  end
end
