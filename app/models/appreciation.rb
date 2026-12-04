class Appreciation < ApplicationRecord
  belongs_to :work, optional: true, touch: true
end
