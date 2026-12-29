require 'rails_helper'

RSpec.describe Recording, type: :model do
  before :each do
    @trombone = create(:instrument, name: "trombone")
    @genre = create(:genre, name: "sonata")
  end

  after :each do
    Work.destroy_all
    Genre.destroy_all
    Instrument.destroy_all
  end

  context "at creation" do
    it "has a work" do
      work = build(:work, title: "Trombone Sonata", genre: @genre)
      work.add_instruments({ @trombone => 1 })
      work.save
      r = build(:recording, movement: create(:movement, work: work))
      expect(r.work.nil?).to be false
      r.work = nil
      expect(r.valid?).to be false
      expect(r.errors['file_name'].to_s).to match(/must be MP3/)
    end

    it "has the correct format" do
      r = build(:recording, file_name: "foobar.foo")
      expect(r.valid?).to be false
      expect(r.errors.messages).to_not be nil
      expect(r.errors.messages[:file_name][0])
        .to match(/must be MP3/)
    end

    it "has a label" do
      r = build(:recording, label: nil)
      expect(r.valid?).to be false
      expect(r.errors.messages[:label].empty?).to be false
    end
  end
end
