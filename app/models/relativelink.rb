class Relativelink < ApplicationRecord
  validates :name, presence: true

  # work_id/participant_idのどちらか一方だけが入る作りなので、両方optionalにして
  # 空でない方だけがtouchされるようにする
  belongs_to :work, optional: true, touch: true
  belongs_to :participant, optional: true, touch: true
end
