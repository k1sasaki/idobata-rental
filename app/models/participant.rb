class Participant < ApplicationRecord
  validates :aka, presence: true

  # actor_idは「まだ俳優でない」ことを示す番兵として0が使われることがあるため、
  # belongs_to(nilなら未設定)だけでは救えない。0のときは実在しないActorを
  # 探しにいってしまうので、使う側は引き続きactor_id != 0のチェックが必要。
  belongs_to :actor, optional: true
  has_many :castings, through: :actor

  # ブラウザからの取込みで先頭/末尾に半角スペースが紛れ込むことがあり、
  # 五十音順ソートの先頭に化けて出る原因になるので保存時に取り除く
  before_validation :stripAka
  def stripAka
    self.aka = aka.strip if aka.present?
  end

  # 2026-08-31: 通称欄がプリセットされた画面(仮名からの正式登録など)では
  # akaにフォーカスが当たらずJSの自動読み推定(yomi-source/yomi-target)が
  # 一度も発火しないまま保存されることがある。yomiが空のまま並び順の先頭に
  # 化けて出る不具合につながるため、保存時の最終防波堤としてここでも埋める。
  before_validation :fillYomi
  def fillYomi
    self.yomi = Yomi.generate(aka) if yomi.blank? && aka.present?
  end

  def to_array()
    # convert to hashedArray
    fields = Participant.column_names # モデル名だけ変えればどこでも使える
    a = Array.new
    i = 0
    fields.each do |content|
      if (fields[i] == "id") || (fields[i] == "created_at") || (fields[i] == "updated_at")
      else
        a.push({fields[i] => self[fields[i]]})
      end
      i += 1
    end
    return a
  end

  # Actorをまだ持っていなければ作って紐づける。既に持っていればそれを返すだけ。
  # 呼び出し元6箇所に重複していた「Actor.new/save!→actor_id=...→save!」を
  # ここに集約し、途中失敗で孤児Actorが残らないようtransactionで包んだ。
  def ensureActor!()
    if self.actor_id.blank? || self.actor_id == 0
      ActiveRecord::Base.transaction do
        actor = Actor.new
        actor.save!
        self.actor_id = actor.id
        self.save!
      end
    end
    return Actor.find(self.actor_id)
  end

  def getRoleList()
    # 登録済みの役割を配列で列挙する
    roles = Array.new
    # actor_idは「まだActorでない」ことを示す番兵として0が使われるので、0は除外する
    if self.actor_id.present? && self.actor_id != 0
      roles.push(Role::ACTOR)
    end
    # Creditに登録されている役割(監督・プロデューサー等)を加える
    Credit.where(:participant_id => self.id).distinct.pluck(:role).each do |role|
      roles.push(role)
    end
    return roles
  end

  def hasBirthday?()
    if self.birth_day_id.present?
      if Thatday.find(self.birth_day_id).certainly != UNSET
        return true
      end
    end
    return false
  end

  def hasDeathday?()
    if self.death_day_id.present?
      if Thatday.find(self.death_day_id).certainly != UNSET
        return true
      end
    end
    return false
  end

  def isDeletable?()
    if self.id.blank? # まだ新規作成中
      return false
    else
      # 参照しているActorがキャスティングから参照されているときは不可
      if self.actor_id.blank? || self.actor_id == 0
        return true
      elsif Casting.where(:actor_id => self.actor_id).size == 0
        return true
      end
      return false
    end
  end


  def self.appeared(workId)
    # その作品に出演済みの人を集める
    participantArray = Array.new
    Casting.each_by_credit_order(workId) do |casting|
      if casting.actor_id.present? && casting.actor_id != 0
        participant = Participant.where(:actor_id => casting.actor_id).first
        participantArray.push(participant)
      end
    end
    return participantArray
  end

  def self.unAppeared(workId)
    # まず出演済みの人を集める
    appearedList = appeared(workId)
    # 全員を同型の配列で取り出す
    list = Array.new
    Participant.orderByYomiForPulldown.each do |participant|
      list.push(participant)
    end
    # 全件から、出演済み者を引いた差集合を求める
    return list - appearedList
  end

  # プルダウン用の並び順。2026-08-29: aka→yomi基準に変更(俳優の漢字名も
  # 読み順で並ぶようになった)。2026-09-12: yomi/aka列をCOLLATE "ja-x-icu"化
  # したことで「ヴ」等の外来音混じり仮名も自然な位置に並ぶようになったため、
  # 従来のtranslate(ヴ→ウ)によるソートキー変換は不要になり撤去。
  def self.orderByYomiForPulldown
    order(:yomi, :aka)
  end


  def self.buildActorId2Aka()
    result = Hash.new
    Participant.all.each do |participant|
      if participant.actor_id.present? && participant.actor_id != 0 
        result[participant.actor_id] = participant.aka
      end
    end
    return result
  end

  def self.buildActorId2Participant()
    result = Hash.new
    Participant.all.each do |participant|
      if participant.actor_id.present? && participant.actor_id != 0
        term = [participant.id, participant.aka]
        result[participant.actor_id] = term
      end
    end
    return result
  end



end
