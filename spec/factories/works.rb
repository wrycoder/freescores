FactoryBot.define do
  factory :work do
    genre
    composed_in { rand(1950..2024) }
    title { Cicero.words(rand(2..8)) }

    transient do
      with_default_part { true }
    end

    after(:build) do |work, evaluator|
      if evaluator.with_default_part && work.parts.empty?
        instrument = Instrument.first || create(:instrument)
        work.add_instruments({ instrument => 1 })
      end
    end
  end
end
