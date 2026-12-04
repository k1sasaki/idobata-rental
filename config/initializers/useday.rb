# 日付の用途
module Useday
  RELEASE_DAY   = "RELEASE_DAY"
  J_RELEASE_DAY = "J_RELEASE_DAY"
  BIRTH_DAY     = "BIRTH_DAY"
  DEATH_DAY     = "DEATH_DAY"
  BASED_DAY     = "BASED_DAY"
  SAW_DAY       = "SAW_DAY"
  REKORDED_DAY  = "REKORDED_DAY"
  BOUGHT_DAY    = "BOUGHT_DAY"

  LABELS = {
    RELEASE_DAY   => "公開日",
    J_RELEASE_DAY => "本邦公開日",
    BIRTH_DAY     => "誕生日",
    DEATH_DAY     => "没年日",
    BASED_DAY     => "基準日",
    SAW_DAY       => "鑑賞日",
    REKORDED_DAY  => "録画日",
    BOUGHT_DAY    => "購入日"
  }.freeze

  def self.label_for(value)
    LABELS[value]
  end
end

# 使い方:
#   Useday.label_for(値)                                      # => ラベル文字列
#   Useday::LABELS.key(ラベル文字列)                            # ラベル→値の逆引き(必要なときだけ)
