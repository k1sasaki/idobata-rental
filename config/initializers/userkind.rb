# ユーザ種別
module Userkind
  VISITOR  = "VISITOR"
  OWNER    = "OWNER"
  FAMILIAR = "FAMILIAR"

  LABELS = {
    VISITOR  => "一見さん",
    OWNER    => "オーナー",
    FAMILIAR => "常連さん"
  }.freeze

  def self.label_for(value)
    LABELS[value]
  end
end

# 使い方:
#   Userkind.label_for(値)                                      # => ラベル文字列
#   Userkind::LABELS.key(ラベル文字列)                            # ラベル→値の逆引き(必要なときだけ)
