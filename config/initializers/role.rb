# 出演者(Participant)の役割
module Role
  ACTOR        = "ACTOR"
  CHARACTER    = "CHARACTER"
  DIRECTOR     = "DIRECTOR"
  PRODUCER     = "PRODUCER"
  DISTRIBUTOR  = "DISTRIBUTOR"
  AUTHOR       = "AUTHOR"
  PLAYER       = "PLAYER"
  PARTICIPANTS = "PARTICIPANTS"

  LABELS = {
    ACTOR        => "俳優",
    CHARACTER    => "登場人物",
    DIRECTOR     => "監督",
    PRODUCER     => "製作",
    DISTRIBUTOR  => "配給者",
    AUTHOR       => "原作者",
    PLAYER       => "演奏者",
    PARTICIPANTS => "出演他"
  }.freeze

  def self.label_for(value)
    LABELS[value]
  end
end

# 使い方:
#   Role.label_for(値)             # => ラベル文字列
#   Role::LABELS.key(ラベル文字列)   # ラベル→値の逆引き(必要なときだけ)
