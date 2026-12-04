module WorksHelper

  def showActorsList(nameList)
    # 途中打ち切りもあるので、人物へのリンクはなし
    # puts("#----- " + "nameList" + ":= " + nameList.inspect())
    actorsList = ""
    separator = ""
    nameList.each do |actorName, participantId, characterName|
      if actorName.present?
        if characterName.present?
          actorsList += separator + actorName + "[" + characterName + "]"
        else
          actorsList += separator + actorName  
        end
        separator = ", "
      end
    end
    return showAbbr(actorsList, LIMIT_ACTORS_LIST_LENGTH) 
  end
  

end
