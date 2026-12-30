require "rails_helper"

RSpec.describe Movement, type: :model do

  context 'at initialization' do
    it 'has a title' do
      test_movement = build(:movement, title: 'ii. Adagio')
      expect(test_movement.title).to eq('ii. Adagio')
    end
  end

  context 'at creation' do
    it 'must belong to a work' do
      test_movement = build(:movement)
      instrument = create(:instrument)
      genre = create(:genre)
      test_work = build(:work,
        title: Cicero.words(6),
        genre: genre
      )
      test_work.add_instruments({ instrument => 1 })
      test_work.save!
      test_movement = test_work.movements.build(
        title: '1. Allegro',
        position: 1
      )
      expect(test_movement.valid?).to be true
    end
  end
end
