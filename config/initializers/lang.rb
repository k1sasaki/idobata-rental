# 言語
module Lang
  JA    = "JA"
  EN    = "EN"
  FR    = "FR"
  IT    = "IT"
  ZH    = "ZH"
  KO    = "KO"
  BOTH  = "BOTH"
  OTHER = "OTHER"

  LABELS = {
    JA    => "日本語",
    EN    => "英語",
    FR    => "フランス語",
    IT    => "イタリア語",
    ZH    => "中国語",
    KO    => "韓国語",
    BOTH  => "2カ国語",
    OTHER => "その他"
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
#   Lang.label_for(値)                                                  # => ラベル文字列
#   options_for_select(Lang.options, {:selected => Lang::JA})           # <select>の選択肢生成
#   Lang::LABELS.key(ラベル文字列)                                        # ラベル→値の逆引き(必要なときだけ)
