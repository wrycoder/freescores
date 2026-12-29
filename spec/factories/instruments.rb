FactoryBot.define do
  factory :instrument do
    sequence(:name) { |n| "Instrument #{n}" }
    sequence(:rank) { |r| "Rank: #{r.ordinalize}" }
    sequence(:family, "a") { |f| "Family: #{f}" }
  end
end
