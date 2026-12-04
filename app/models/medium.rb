class Medium < ApplicationRecord
  validates :identity_name, presence: true
  validates :identity_name, uniqueness: true

  # 採番支援の頭出し用プルダウン候補。identity_nameから末尾の連番を除いた
  # 「ブランド名」ごとに集計し、2件以上ある(=実際に連番運用している)
  # ものだけを対象にする。セルビデオ(SOLD)は型番が製品側で決まっていて
  # 「次の番号」という概念がないため、RECORDEDだけに絞る。
  def self.recordedBrands
    # Ruby 2.6にはArray#tallyが無いのでeach_with_objectで集計する
    brandCounts = Medium.where(:medium_kind => MediumKind::RECORDED)
      .pluck(Arel.sql("regexp_replace(identity_name, '[0-9]+$', '')"))
      .each_with_object(Hash.new(0)) { |brand, counts| counts[brand] += 1 }
    return brandCounts.select { |_, count| count >= 2 }.keys.sort
  end
end
