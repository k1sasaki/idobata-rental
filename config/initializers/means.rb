# 鑑賞手段
module Means
  THEATER   = "THEATER"
  BROADCAST = "BROADCAST"
  RECORDED  = "RECORDED"
  ON_DEMAND = "ON_DEMAND"
  RENTAL    = "RENTAL"
  SELLVIDEO = "SELLVIDEO"

  LABELS = {
    THEATER   => "映画館",
    BROADCAST => "放送",
    RECORDED  => "録画",
    ON_DEMAND => "オン・デマンド",
    RENTAL    => "レンタル・メディア",
    SELLVIDEO => "セル・メディア"
  }.freeze

  def self.label_for(value)
    LABELS[value]
  end

  # options_for_selectにそのまま渡せる[ラベル, 値]の配列。使わないなら削除可
  def self.options
    LABELS.map { |value, label| [label, value] }
  end
end

# 使い方:
#   Means.label_for(値)                                                    # => ラベル文字列
#   options_for_select(Means.options, {:selected => Means::THEATER})       # <select>の選択肢生成
#   Means::LABELS.key(ラベル文字列)                                          # ラベル→値の逆引き(必要なときだけ)
