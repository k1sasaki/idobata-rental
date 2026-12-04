module Yomi
  # MeCab(-Oyomi)でカタカナ読みを推定する。空文字/nilはそのまま返す。
  def self.generate(text)
    return text if text.blank?
    IO.popen(["mecab", "-Oyomi"], "r+") do |io|
      io.write(text)
      io.close_write
      io.read.strip
    end
  end

  # 2026-09-01: 頭出し用。yomiは常にカタカナ保存なので、ひらがなで入力
  # されても照合できるよう、ひらがな部分だけカタカナに変換しておく
  # (コードポイントが一定のオフセットで対応する範囲なのでtrで変換可能)。
  def self.toKatakana(text)
    return text if text.blank?
    text.tr("ぁ-ゖ", "ァ-ヶ")
  end
end
