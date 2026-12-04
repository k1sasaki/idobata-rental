class Actor < ApplicationRecord

  has_one :participant, foreign_key: :actor_id
  has_many :castings, foreign_key: :actor_id
  # Castingの変更でActorがtouchされたら、そのActorに紐づくParticipantも連鎖してtouchする
  after_touch { participant&.touch }

  def getParticipantId()
    particpant = Participant.where(:actor_id => self.id).first
    if particpant.present?
      return particpant.id
    end
    return "-"
  end

  def getParticipantAka()
    particpant = Participant.where(:actor_id => self.id).first
    if particpant.present?
      return particpant.aka
    end
    return "-"
  end

  def getWorkNameList()
    nameList = ""
    Casting.each_by_work_order(self.id) do |casting|
      if casting.temp_work_name.present?
        nameList += casting.temp_work_name
      else
        nameList += Work.find(casting.work_id).concateName()
      end
      if casting.character_id.present?
        characterName = Character.find(casting.character_id).temp_part_name
        if characterName.present?
          nameList += "<" + characterName + ">"
        end
      end
      nameList += ", "
    end
    return nameList
  end

  # def getCharacterNames()
  #   # このActorが出演している配役名を洗い出す
  #   result = ""
  #   # Casting.where(:actor_id => self.id).order(work_order: "ASC").order(id: "ASC").each do |casting|
  #   Casting.each_by_work_order(self.id) do |casting|
  #     if casting.work_id.present? && casting.work_id > 0 
  #       workName = Work.find(casting.work_id).aka
  #     else
  #       workName = casting.temp_work_name
  #     end        
  #     characterName = Character.find(casting.character_id).temp_part_name
  #     if workName.present?
  #       result += workName
  #       if characterName.present?
  #         result += "<" + characterName + ">, "
  #       else
  #         result += ", "
  #       end
  #     end
  #   end
  #   return result
  # end


end
