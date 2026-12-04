# 媒体種別
module MediumKind
  SOLD     = "SOLD" # 旧CELLEDの誤字を修正(2026-09-04、DBもマイグレーションで移行済み)
  RECORDED = "RECORDED"

  LABELS = {
    SOLD     => "セルビデオ",
    RECORDED => "放送録画"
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
#   MediumKind.label_for(値)                                                        # => ラベル文字列
#   options_for_select(MediumKind.options, {:selected => MediumKind::SOLD})         # <select>の選択肢生成
#   MediumKind::LABELS.key(ラベル文字列)                                              # ラベル→値の逆引き(必要なときだけ)
