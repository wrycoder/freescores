class Recording < ApplicationRecord
  belongs_to :movement
  has_one :work, through: :movement
  validates_presence_of :label
  validates :file_name,
    presence: true,
    format: { with: /\.mp3\z/,
      message: 'must be MP3' }
end
