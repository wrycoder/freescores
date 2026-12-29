require 'rails_helper'

RSpec.describe Score, type: :model do
  before :each do
    @flute = create(:instrument, name: "flute")
    @genre = create(:genre, name: "fantasia")
  end

  after :each do
    Work.destroy_all
    Genre.destroy_all
    Instrument.destroy_all
  end

  context "at creation" do
    it "has a work" do
      s = build(:score)
      work = build(:work, title: "Flute Fantasia", genre: @genre)
      work.add_instruments({ @flute => 1 })
      work.save
      s = build(:score, movement: create(:movement, work: work))
      expect(s.work.nil?).to be false
      s.work = nil
      expect(s.valid?).to be false
    end

    it "has the correct format" do
      s = build(:score, file_name: "basic.foo")
      expect(s.valid?).to be false
      expect(s.errors.messages).to_not be nil
      expect(s.errors.messages[:file_name][0])
        .to match(/must be in PDF/)
    end

    it "has a label" do
      s = build(:score, label: nil)
      expect(s.valid?).to be false
      expect(s.errors.messages[:label].empty?).to be false
    end
  end

  context "at runtime" do
  end
end
