# 画質状態(DBのconditionカラムがstring型で実際には"0"等の文字列が入っているため、
# 定数も文字列にして合わせる。旧コードは整数(1/0/-1)だったため表示ラベルが常に空欄というバグがあった)
module Condition
  HIGH   = "1"
  NORMAL = "0"
  BAD    = "-1"

  LABELS = {
    HIGH   => "高画質",
    NORMAL => "普通",
    BAD    => "乱れあり"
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
#   Condition.label_for(値)                                                # => ラベル文字列
#   options_for_select(Condition.options, {:selected => Condition::NORMAL}) # <select>の選択肢生成
#   Condition::LABELS.key(ラベル文字列)                                      # ラベル→値の逆引き(必要なときだけ)
