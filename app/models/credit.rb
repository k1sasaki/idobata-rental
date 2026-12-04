class Credit < ApplicationRecord
  belongs_to :work, touch: true
  belongs_to :participant, touch: true
end
