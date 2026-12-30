require "rails_helper"

RSpec.describe Work, type: :model do
  let(:hurdygurdy) { create(:instrument, name: "hurdygurdy") }

  def build_saved_work(instruments:, **attrs)
    genre = attrs.delete(:genre) || create(:genre)
    build(:work, genre: genre, with_default_part: false, **attrs).tap do |work|
      work.add_instruments(instruments)
      work.save!
    end
  end

  context "on creation" do
    it "requires a title" do
      genre = create(:genre)
      work = build(:work, title: nil, genre: genre)
      work.add_instruments({ hurdygurdy => 1 })
      expect(work).not_to be_valid

      work.title = Cicero.words(6)
      expect(work).to be_valid
    end

    it "requires a genre" do
      work = build(:work, genre: nil)
      work.add_instruments({ hurdygurdy => 1 })
      expect(work).not_to be_valid

      work.genre = create(:genre)
      expect(work).to be_valid
    end

    it "requires a year of composition" do
      genre = create(:genre)
      work = build(:work, genre: genre, composed_in: nil)
      work.add_instruments({ hurdygurdy => 1 })
      expect(work).not_to be_valid

      work.composed_in = 2010
      expect(work).to be_valid
    end

    it "does not require a score" do
      genre = create(:genre)
      work = build(:work, genre: genre)
      work.add_instruments({ hurdygurdy => 1 })
      expect(work).to be_valid
    end

    it "defaults ascap status to false" do
      genre = create(:genre)
      work = build(:work, genre: genre)
      expect(work.ascap?).to be false
    end

    it "requires at least one part" do
      genre = create(:genre)
      piano = create(:instrument, name: "piano", rank: 1000, family: "keyboard")
      work = build(:work, genre: genre, with_default_part: false)
      expect(work).not_to be_valid

      work.add_instruments({ piano => 1 })
      expect(work).to be_valid

      work.save!
      expect(work).to be_persisted
      expect(work.parts.count).to eq(1)
    end

    it "requires a lyricist when vocal" do
      genre = create(:genre, name: "hymn", vocal: true)
      choir = create(:instrument, name: "choir", rank: 250, family: "vocal ensemble")
      work = build(:work, genre: genre)
      work.add_instruments({ choir => 1 })
      expect(work).not_to be_valid

      work.lyricist = "Elmer Schlondorff"
      expect(work).to be_valid
    end

    it "rejects duplicate titles" do
      genre = create(:genre)
      instrument = create(:instrument)
      build_saved_work(title: "Buttons and Bows", genre: genre, instruments: { instrument => 1 })

      duplicate = build(:work, title: "Buttons and Bows", genre: genre)
      duplicate.add_instruments({ instrument => 1 })
      expect { duplicate.save! }.to raise_error(ActiveRecord::RecordNotUnique)
    end
  end

  context "at runtime" do
    it "lists its instruments" do
      harmonica = create(:instrument, name: "harmonica", rank: 7500, family: "reeds")
      piano     = create(:instrument, name: "piano", rank: 7550, family: "keyboard")
      bass      = create(:instrument, name: "contrabass", rank: 7525, family: "strings")
      genre     = create(:genre, name: "Miscellaneous Trio")

      work = build_saved_work(
        genre: genre,
        instruments: { harmonica => 2, piano => 1, bass => 1 }
      )

      ensemble = work.list_instruments
      expect(ensemble.length).to eq(3)
      expect(ensemble[0][0]).to eq(2)
      expect(ensemble[1][1]).to include("contrabass")
      expect(ensemble[2][1]).to include("piano")
    end

    it "reports whether it is written for a given instrument" do
      genre    = create(:genre, name: "duo sonata", vocal: false)
      mandolin = create(:instrument, name: "mandolin")
      violin   = create(:instrument, name: "violin")
      piano    = create(:instrument, name: "piano")

      work_1 = build_saved_work(genre: genre, instruments: { mandolin => 1, violin => 1 })
      work_2 = build_saved_work(genre: genre, instruments: { violin => 1, piano => 1 })
      work_3 = build_saved_work(genre: genre, instruments: { mandolin => 1, piano => 1 })

      expect(work_1.written_for?("piano")).to be false
      expect(work_1.written_for?("mandolin")).to be true
      expect(work_2.written_for?("violin")).to be true
      expect(work_2.written_for?("piano")).to be true
      expect(work_3.written_for?("violin")).to be false
      expect(work_3.written_for?("mandolin")).to be true
    end

    it "supports recorded and part-ranking scopes" do
      trio_genre = create(:genre, name: "Piano Trio", vocal: false)
      solo_genre = create(:genre, name: "Solo Sonata", vocal: false)
      cello      = create(:instrument, name: "cello", rank: 200, family: "strings")
      piano      = create(:instrument, name: "piano", rank: 500, family: "keyboard")
      violin     = create(:instrument, name: "violin", rank: 100, family: "strings")

      unrecorded_work = build_saved_work(
        genre: trio_genre,
        title: Cicero.words(5),
        composed_in: 1969,
        instruments: { violin => 1, cello => 1, piano => 1 }
      )
      recorded_work = build_saved_work(
        genre: trio_genre,
        title: Cicero.words(6),
        composed_in: 2003,
        instruments: { violin => 1, cello => 1, piano => 1 }
      )
      mvmt = recorded_work.movements.create!(title: Cicero.words(1), position: 1)
      mvmt.recordings.create!(label: mvmt.title, file_name: "#{mvmt.title}.mp3")

      cello_work = build_saved_work(
        genre: solo_genre,
        title: Cicero.words(4),
        composed_in: 2011,
        instruments: { cello => 1 }
      )
      cello_mvmt = cello_work.movements.create!(title: Cicero.words(1), position: 1)
      cello_mvmt.recordings.create!(label: cello_mvmt.title, file_name: "#{cello_mvmt.title}.mp3")

      build_saved_work(
        genre: solo_genre,
        title: Cicero.words(7),
        composed_in: 2018,
        instruments: { hurdygurdy => 1 }
      )

      expect(Work.recorded.map(&:id)).to eq([recorded_work.id, cello_work.id])

      sorted_parts = unrecorded_work.parts.sort_by(&:instrument_rank)
      expect(sorted_parts.first.instrument.name).to eq("violin")
      expect(sorted_parts.last.instrument.name).to eq("piano")
    end

    it "sorts and filters works by genre and solo scope" do
      trio_genre     = create(:genre, name: "piano trio")
      symphony_genre = create(:genre, name: "symphony")
      solo_genre     = create(:genre, name: "solo concerto")
      sonata_genre   = create(:genre, name: "sonata")

      orchestra  = create(:instrument, name: "orchestra", rank: 800)
      violin     = create(:instrument, name: "violin", rank: 350)
      viola      = create(:instrument, name: "viola", rank: 360)
      cello      = create(:instrument, name: "cello", rank: 370)
      piano      = create(:instrument, name: "piano", rank: 400)
      contrabass = create(:instrument, name: "contrabass", rank: 380)
      horn       = create(:instrument, name: "horn", rank: 210)
      _trombone  = create(:instrument, name: "trombone", rank: 240)
      _unused    = [viola, contrabass]

      3.times do
        build_saved_work(genre: trio_genre, instruments: { cello => 1, piano => 1, violin => 1 })
      end
      2.times do
        build_saved_work(genre: symphony_genre, instruments: { orchestra => 1 })
      end

      [violin, horn, piano, cello].each do |instrument|
        build_saved_work(genre: sonata_genre, instruments: { instrument => 1 })
        build_saved_work(genre: solo_genre, instruments: { instrument => 1, orchestra => 1 })
      end

      expect(Work.count).to eq(13)
      first_work = Work.all.sort.first
      last_work  = Work.all.sort.last

      expect(first_work.genre).to eq(sonata_genre)
      expect(first_work.parts.sort.first.instrument).to eq(horn)
      expect(last_work.genre).to eq(symphony_genre)
      expect(Work.solo.length).to eq(6)
    end
  end
end
