require 'rails_helper'

RSpec.describe Part, type: :model do
  context "on creation" do
    it "requires a work and an instrument" do
      expect { create(:part) }.to raise_error(ActiveRecord::RecordInvalid)

      genre = create(:genre)
      work = build(:work, genre: genre)
      part = build(:part, work: work)
      expect(part).not_to be_valid

      instrument = create(:instrument)
      work.add_instruments({ instrument => 1 })
      work.save!

      expect(work.parts.first).to be_valid
    end

    it "requires a quantity" do
      genre = create(:genre)
      instrument = create(:instrument)

      work = build(:work, genre: genre)
      work.add_instruments({ instrument => nil })
      expect { work.save! }.to raise_error(ActiveRecord::RecordInvalid)

      valid_work = build(:work, genre: genre)
      valid_work.add_instruments({ instrument => 1 })
      valid_work.save!

      expect(valid_work).to be_persisted
      expect(valid_work.parts.first.quantity).to eq(1)
    end
  end

  context "at runtime" do
    it "sorts parts by instrument rank" do
      genre = create(:genre)
      piano     = create(:instrument, name: "piano", rank: 500)
      violin    = create(:instrument, name: "violin", rank: 100)
      cello     = create(:instrument, name: "cello", rank: 300)
      trumpet   = create(:instrument, name: "trumpet", rank: 150)
      harmonica = create(:instrument, name: "harmonica", rank: 175)

      work_1 = build(:work, genre: genre).tap do |w|
        w.add_instruments({ piano => 1, cello => 1, violin => 1 })
        w.save!
      end
      work_2 = build(:work, genre: genre).tap do |w|
        w.add_instruments({ cello => 1, trumpet => 1, piano => 1 })
        w.save!
      end
      work_3 = build(:work, genre: genre).tap do |w|
        w.add_instruments({ piano => 1, harmonica => 1, cello => 1 })
        w.save!
      end

      expect([piano, harmonica, trumpet].sort.map(&:name).first).to eq("trumpet")
      expect([harmonica, cello, violin].sort.map(&:name).first).to eq("violin")
      expect(work_1).to be_persisted
      expect(work_2.parts.sort.first.instrument.name).to eq("trumpet")
      expect(work_2.parts.sort.last.instrument.name).to eq("piano")
      expect(work_3.parts.sort.first.instrument.name).to eq("harmonica")
    end
  end
end

