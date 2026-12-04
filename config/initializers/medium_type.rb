# 媒体タイプ
module MediumType
  BR       = "BR"
  DOWNLOAD = "DOWNLOAD"
  DVD      = "DVD"
  VHS      = "VHS"

  LABELS = {
    BR       => "BlueRay",
    DOWNLOAD => "DOWNLOAD",
    DVD      => "DVD",
    VHS      => "VHS"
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
#   MediumType.label_for(値)                                                # => ラベル文字列
#   options_for_select(MediumType.options, {:selected => MediumType::BR})   # <select>の選択肢生成
#   MediumType::LABELS.key(ラベル文字列)                                      # ラベル→値の逆引き(必要なときだけ)
