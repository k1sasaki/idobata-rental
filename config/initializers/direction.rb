# 並び順の「向き」。Recommendの基準とは独立に持つ(お奨め順だけは常に降順で無視される)。
module Direction
  ASC  = "ASC"
  DESC = "DESC"

  LABELS = {
    ASC  => "昇順",
    DESC => "降順"
  }.freeze

  def self.label_for(value)
    LABELS[value]
  end

  def self.flip(value)
    (value == DESC) ? ASC : DESC
  end
end
