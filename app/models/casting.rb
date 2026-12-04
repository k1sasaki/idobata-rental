class Casting < ApplicationRecord

  belongs_to :work, optional: true, touch: true
  belongs_to :actor, optional: true, touch: true
  belongs_to :character, optional: true
  has_one :participant, through: :actor

  # ブラウザからの取込みで先頭/末尾に半角スペースやタブが紛れ込むことがあり、
  # 通称の昇順ソートが乱れる原因になるので保存時に取り除く
  before_validation :stripTempNames
  def stripTempNames
    self.temp_actor_name = temp_actor_name.strip if temp_actor_name.present?
    self.temp_work_name = temp_work_name.strip if temp_work_name.present?
  end


  def getWorkAka()
    if self.work_id.present?
      work = Work.find(self.work_id)
      return work.aka
    else
      return self.temp_work_name
    end
  end

  def getWorkFullName()
    if self.work_id.present?
      work = Work.find(self.work_id)
      result = work.aka
      if work.sub_title.present?
        result += " " + work.sub_title
      elsif work.identifier.present?
        result += " " + work.identifier
      end
      return result 
    else
      return self.temp_work_name
    end
  end

  def getCharacterName()
    if self.character_id.present?
      return self.character.temp_part_name
    end
    return "-"
  end

  def getActorNameAnyway()    # getTempActorName()
    if self.actor_id.present? && self.actor_id != 0 
#      return Participant.where(:actor_id => self.actor_id).first.aka
      return ""
    else
      return self.temp_actor_name
    end
  end

  def getActorNameBoth()
    result = ""
    if self.actor_id.present? && self.actor_id != 0 
      result = Participant.where(:actor_id => self.actor_id).first.aka
    end
    if self.temp_actor_name.present?
      result = "(" + self.temp_actor_name + ")"
    end
    return result
  end



  def getTempParName()
    if self.character_id.present? && self.character_id != 0
      return Character.find(self.character_id).temp_part_name  
    else
      return "----"
    end
  end



#-- class methods  

  # def self.getWorkList(actorId)
  #   works = Array.new
  #   # Casting.where(:actor_id => actorId).order(work_order: "ASC").order(id: "ASC").each do |casting|
  #   Casting.each_by_work_order(actorId) do |casting|
  #     works.push(Work.find(casting.work_id))
  #   end
  #   return works
  # end

  def self.getWorkNameListByActor(actorId) # Actorから作品名一覧を作る
    dbgTitle("Casting", "getWorkNameListByActor", "enter")

    workNames = Hash.new
    #Casting.where(:actor_id => actorId).order(work_order: "ASC").order(id: "ASC").each do |casting|
    Casting.each_by_work_order(actorId) do |casting|
      dbgLog("casting.id", casting.id)
      dbgLog("casting.work_id", casting.work_id)

      # 配役名があれば取り出しておく
      characterName = nil  
      if casting.character_id.present?
        characterName = Character.find(casting.character_id).temp_part_name
      end
      if casting.temp_work_name.present?
        name = casting.temp_work_name
        if characterName.present?
          name = name + "<" + characterName + ">"
        end
        # work.idの代わりにcasting.idを与える
        workNames[name] = "#" + casting.id.to_s
      elsif casting.work_id.present? && casting.work_id > 0
        work = Work.find(casting.work_id)
#        name = work.aka
        name = work.concateName()
        if characterName.present?
          name = name + "<" + characterName + ">"
        end
        workNames[name] = casting.work_id
      else
      end
    end
    return workNames
  end

  def self.getParticipantNameList(workId) # Workからキャスティングオーダ順に出演者一覧を作る。
    dbgTitle("Casting", "getParticipantNameList", "enter")
    participantNames = Hash.new

    Casting.each_by_credit_order(workId) do |casting|

      dbgLog("casting.id", casting.id)
      # 配役名があれば取り出しておく
      characterName = nil  
      if casting.character_id.present?
        charTest = Character.where(:id => casting.character_id)
        if charTest.present?
          characterName = Character.find(casting.character_id).temp_part_name
        else
          # バグ時のテストコード
          characterName = "lostCharacterName!!"
        end

      end
      if casting.temp_actor_name.present?
        name = casting.temp_actor_name

        dbgLog("temp_actor_name", casting.temp_actor_name)

        if characterName.present?
          name = name + "[" + characterName + "]"
        end
        # participant.idの代わりにcasting.idを与える
        participantNames[name] = "#" + casting.id.to_s
      elsif casting.actor_id.present?
        dbgLog("casting.actor_id", casting.actor_id)

        participant = Participant.where(:actor_id => casting.actor_id).first

        dbgLog("participant", participant.inspect)

        if participant.present?
          name = participant.aka
          if characterName.present?
            name = name + "[" + characterName + "]"
          end
          participantNames[name] = participant.id
        end
      else
      end
    end
    return participantNames
  end

  
  # def self.getAllParticipantNames() # 全出演者一覧を作る
  #   puts("#-------------  Casting#getAllParticipantNames ")
  #   participantNames = Hash.new
  #   Casting.all.each do |casting|
  #     puts("#-- casting.id:=" + casting.id.to_s)
  #     # 配役名があれば取り出しておく
  #     characterName = nil  
  #     if casting.character_id.present?
  #       characterName = Character.find(casting.character_id).temp_part_name
  #     end
  #     if casting.temp_actor_name.present?
  #       name = casting.temp_actor_name

  #       puts("#-- temp_actor_name:=" + casting.temp_actor_name)

  #       if characterName.present?
  #         name = name + "[" + characterName + "]"
  #       end
  #       # participant.idの代わりにcasting.idを与える
  #       participantNames[name] = "#" + casting.id.to_s
  #     elsif casting.actor_id.present?
  #       puts("#-- casting.actor_id:=" + casting.actor_id.to_s)

  #       participant = Participant.where(:actor_id => casting.actor_id).first

  #       puts("#-- participant:=" + participant.inspect)

  #       if participant.present?
  #         name = participant.aka
  #         if characterName.present?
  #           name = name + "[" + characterName + "]"
  #         end
  #         participantNames[name] = participant.id
  #       end
  #     else
  #     end
  #   end
  #   return participantNames.sort_by{|key, value| key}
  # end

  # オリジナルイテレータ。ブロックなしなら配列を返す

  def self.each_by_credit_order(workId)
    # その作品についてクレジットオーダ順にキャスティングを返す
    # puts("Casting#each_by_credit_order entry")
    # puts(workId)
    if block_given?
      Casting.where(:work_id => workId).order(credit_order: "ASC").order(id: "ASC").each do |casting|
        yield casting
      end
    else
      return Casting.where(:work_id => workId).order(credit_order: "ASC").order(id: "ASC")
    end
  end
  
  def self.each_by_work_order(actorId)
    # その俳優について作品指定順に出演作のキャスティングを返す
    # puts("Casting#each_by_work_order entry")
    # puts(actorId)
    if block_given?
      Casting.where(:actor_id => actorId).order(work_order: "ASC").order(id: "ASC").each do |casting|
        yield casting
      end
    else
      return Casting.where(:actor_id => actorId).order(work_order: "ASC").order(id: "ASC")
    end
  end

  def self.setWorkOrdersByRelease(actorId)
    # その俳優について作品の公開年月順に出演作のキャスティングのwork_orderをリナンバする
    # puts("Casting#setWorkOrderByRelease entry")
    # puts(actorId)

    # casting.id => 公開日 のハッシュを作る
    i = 0
    castingIdsHash = Hash.new
    Casting.where(:actor_id => actorId).each do |casting|
      aWork = Work.find(casting.work_id)
      releaseDate = Thatday.find(aWork.release_date_id)
      dateDegit = releaseDate.getThatdayDegit()
      if dateDegit.start_with?("?") # 不明日は"????????"
        i += 1
        dateDegit = "????" + i.to_s.rjust(4, '0')
      end
      castingIdsHash[casting.id] = dateDegit
    end      

    # puts("castingIdsHash:=")
    # puts(castingIdsHash)

    # 公開日順にソートした配列
    sortedHash = castingIdsHash.sort_by{|castingId, dateDegit| dateDegit}
    # puts("sortedHash:=")
    # puts(sortedHash.inspect)

    # その俳優のキャスティングのwork_orderをリナンバする
    i = 0
    sortedHash.each do |castingId, dateDegit|
      i += 1
      aCasting = Casting.find(castingId)
      aCasting.work_order = i
      aCasting.save!
    end
  end


end
