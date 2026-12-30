class Movement < ApplicationRecord
  belongs_to :work
  has_many :recordings
  has_many :scores
end
