# メディアでの記録密度
module Density
  DR = "DR"
  HS = "HS"

  LABELS = {
    DR => "標準",
    HS => "倍速以上"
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
#   Density.label_for(値)                                              # => ラベル文字列
#   options_for_select(Density.options, {:selected => Density::DR})     # <select>の選択肢生成
#   Density::LABELS.key(ラベル文字列)                                    # ラベル→値の逆引き(必要なときだけ)
