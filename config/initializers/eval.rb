# 評価(値は他と違い整数)
module Eval
  LOVE    = 2
  LIKE    = 1
  NOT_BAD = 0
  DISLIKE = -1

  LABELS = {
    LOVE    => "大好き",
    LIKE    => "好き",
    NOT_BAD => "悪くはない",
    DISLIKE => "嫌い"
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
#   Eval.label_for(値)                                                  # => ラベル文字列
#   options_for_select(Eval.options, {:selected => Eval::LIKE})         # <select>の選択肢生成
#   Eval::LABELS.key(ラベル文字列)                                        # ラベル→値の逆引き(必要なときだけ)
