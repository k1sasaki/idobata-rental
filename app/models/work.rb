class Work < ApplicationRecord

  has_many :castings

  validates :aka, presence: true
  # attr_writer :actor_name, :actor_nr, :work_nr

  # ブラウザからの取込みで先頭/末尾に半角スペースが紛れ込むことがあり、
  # 五十音順ソートの先頭に化けて出る原因になるので保存時に取り除く
  before_validation :stripAka
  def stripAka
    self.aka = aka.strip if aka.present?
    self.sub_title = sub_title.strip if sub_title.present?
    self.original_title = original_title.strip if original_title.present?
    self.identifier = identifier.strip if identifier.present?
    self.series_name = series_name.strip if series_name.present?
  end

  # 2026-08-31: participant.rbと同じ理由(通称欄がプリセットされた画面では
  # JSの自動読み推定が発火しないことがある)。保存時の最終防波堤。
  before_validation :fillYomi
  def fillYomi
    self.yomi = Yomi.generate(aka) if yomi.blank? && aka.present?
  end

  def to_array()
    # convert to hashedArray
    fields = Work.column_names # モデル名だけ変えればどこでも使える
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

  def hasReleaseday?()
    if self.release_date_id.present? && self.release_date_id > 0 
      if Thatday.find(self.release_date_id).certainly != UNSET
        return true
      end
    end
    return false
  end

  def concateName()
    # 副題または識別名を後置する。副題優先
    result = normalize(self.aka)
    if self.sub_title.present?
      result += " " + self.sub_title
    elsif self.identifier.present?
      result += " " + self.identifier
    end
    return result
  end

  def concateNameWithSeason()
    # 副題または識別名を後置する。副題優先とし、あればシーズン番号値も後置
    result = normalize(self.aka)
    if self.sub_title.present?
      result += " " + self.sub_title
    elsif self.identifier.present?
      result += " " + self.identifier
    end
    if self.series_serial.present?
      result += "#" + self.series_serial
    end
    return result
  end



  def hasCasting?()
    if Casting.where(:work_id => self.id).size > 0
      true
    else
      false
    end
  end

  def isDeletable?()
    if self.id.blank? # まだ新規作成中
      return false
    else
      # 参照されているCastingが一つでもあれば不可
      if Casting.where(:work_id => self.id).size != 0
        return false
      end
      return true
    end
  end

  # この作品に出演しているactorを取り出す
  def getActorsList()
    list = Hash.new
    Casting.where(:work_id => self.id).each do |casting|
      if casting.actor_id.present?
        list[casting.actor_id] = self.aka 
      end
    end
    return list
    # actor_id => work_aka,....
  end

  # この作品に出演しているキャストをすべて取り出す。引数で指定された作品に出演しているactorを除く
  def getCastingList(exceptWorkId)
    # 対象外のactorリストを作る
    exceptWork = Work.find(exceptWorkId)
    exceptActorsList = exceptWork.getActorsList()
    # キャスティングリストを作る
    list = Array.new
    Casting.where(:work_id => self.id).order(credit_order: :ASC).each do |casting|
      # キャスティングのactor_idが有効で
      if casting.actor_id.present?
        # それが対象外作品に出演しているなら
        if exceptActorsList[casting.actor_id].present?
          # 追加しない
        else
          # 出演していないなら追加する
          list.push(casting)
        end
      else
        # actorが登録されていないなら追加する
        list.push(casting)
      end
    end
    return list
  end


#--- クラスメソッド --------------------

  def self.buildSelectionListByName()
    list = Array.new
    Work.order(aka: "ASC").order(series_name: "ASC").order(series_serial: "ASC").order(sub_title: "ASC").each do |work|
        element = Array.new
      element.push(work.concateName())
      element.push(work.id)
      list.push(element)
    end
    return list
  end

  def self.appearedArrayList(actorId)
    # この人が出演している作品を取り出す
    list = Array.new
    Casting.each_by_work_order(actorId) do |casting|
      if casting.work_id.present?
        work = Work.find(casting.work_id)
        element = Array.new
        element.push(work.concateName())
        element.push(work.id)
        list.push(element)
      end
    end
    #return list.sort
    return list
  end

  def self.unAppearedArrayList(actorId)
    # この作品に出演していない人を取り出す

    # まず出演者を取り出し
    appearedList = appearedArrayList(actorId)
    ## そのactor以外のCastingを取り出しても、その人がこの作品に出ていることもある
    # 全件リストを取り出し
    list = Array.new
    Work.order(aka: "ASC").order(series_name: "ASC").order(series_serial: "ASC").order(sub_title: "ASC").each do |work|
      element = Array.new
      element.push(work.concateName())
      element.push(work.id)
      list.push(element)
    end
    # 全件リストと出演リストの差集合をとる
    #return list.sort - appearedList
    return list - appearedList
  end

  def self.otherWorkList(workId)
    # 指定された作品を除く、全作品名のリストを取り出す
    list = Array.new
    # 全件・・・ただし指定作品を除いて
    Work.where.not(:id => workId).order(aka: "ASC").order(series_name: "ASC").order(series_serial: "ASC").order(sub_title: "ASC").each do |work|
      element = Array.new
      # element.push(work.concateName())
      # シーズンがあればそれも加味して
      element.push(work.concateNameWithSeason())
      element.push(work.id)
      list.push(element)
    end
    return list
  end


  def self.buildWorkId2NameList()
    # 作品id=> [[人物名または仮人物名、あればparticipants.id、あれば役名]term,....]list
    # 以下を併用する
    # actor.idをキーとしてparticipant.akaを牽けるハッシュを作っておく
    actor2Participant = Participant.buildActorId2Participant
    # character.idをキーとして、配役名を求めるハッシュも作っておく
    character2Name = Character.buildId2Name()    
    # works+castingsを作る(akaは不要だがデバッグ支援用)
    query = "SELECT
              works.id AS id, works.aka, 
              castings.temp_work_name, castings.credit_order, castings.actor_id, castings.temp_actor_name, castings.character_id, castings.updated_at 
              FROM works
              LEFT JOIN castings ON works.id = castings.work_id
              ORDER BY works.id, credit_order, castings.created_at
            "
    works = Work.find_by_sql(query)
    # 空なら処理なし・・・利用開始時
    if works.count == 0
      return nil
    end
    # ハッシュ構築
    result = Hash.new
    oldWorkId = nil
    # 初回の空と、最終回の掃き出しに注意
    list = Array.new
    term = Array.new
    works.each do |work|
      if work.id != oldWorkId
        if oldWorkId != nil
          # ハッシュ、書き出し
          result[oldWorkId] = list
          list = Array.new
        end
        oldWorkId = work.id
      end
      # 役名と、あればparticipant.idを取り出す
      if work.actor_id.present? && work.actor_id 
        participant = actor2Participant[work.actor_id] # 有効なら必ずある
        participantId = participant[0]
        actorName = participant[1]
      else
        participantId = nil
        actorName = work.temp_actor_name
      end
      # あれば役名を取り出す
      charactorName = character2Name[work.character_id]
      # 一組みの配列として
      term = [actorName, participantId, charactorName]
      # リストに追加する
      list.push(term)
    end
    # 仕掛かりのリストをハッシュに
    result[oldWorkId] = list
    return result

  end


  private

    def normalize(orginalName)
      # スペース削除
      orginalName.gsub(/%w/,"")
      return orginalName
    end


end  