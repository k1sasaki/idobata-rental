# 並び順の「基準」。昇順・降順は関与しない(それはDirectionの役目)。
module Recommend
  ALPHABETICAL = "ALPHABETICAL"
  ID           = "ID"
  TOUCHED      = "TOUCHED"

  LABELS = {
    ALPHABETICAL => "辞書順",
    ID           => "新着順",
    TOUCHED      => "お奨め順"
  }.freeze

  def self.label_for(value)
    LABELS[value]
  end
end
