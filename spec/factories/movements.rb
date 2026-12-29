FactoryBot.define do
  factory :movement do
    association :work, factory: :work
    title { "MyString" }
    position { 1 }
  end
end
