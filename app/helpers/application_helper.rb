module ApplicationHelper

  def amIowner?()
    # Vault PIN でログイン中の「元祖オーナー」か、
    # kind=OWNER に昇格したファミリア(共同編集者)ならtrue
    if session[:amIowner].present?
      return true
    end
    if session[:amIfamiliar].present?
      user = User.find_by(:id => session[:amIfamiliar])
      return user.present? && user.kind == Userkind::OWNER
    end
    return false
  end

  def amIfamiliar?()
    if session[:amIfamiliar].present?
      return true
    else
      return false
    end
  end

  def isHereServer?()
    if request.remote_ip.to_s == "127.0.0.1"
      return true
    end
    return false 
  end

  def showUserName(userId)
    if userId.present?
      if userId != 0
        return User.find(userId).name
      else
        return ""
      end
    else
      return ""
    end
  end
  
  def setOwner()
    session[:amIowner] = true
  end

  def resetOwner()
    # session[:amIowner] = false
    session.delete(:amIowner)    
  end

  def resetFamiliar()
    # session[:amIowner] = false
    session.delete(:amIfamiliar)    
  end

  def showOwnerName()
    return session[:ownerName]
  end

  def isSignedIn?()
    session[:ownerName].present?
  end

  def getNominee(theRecord)
    case theRecord.class.to_s
    when "Work"
      theRecord.aka
    when "Participant"
      theRecord.aka
    when "Thatday"
      therRecord.getThatday()
    when "Appreciation"
      Work.find(theRecord.work_id).aka
    when "Rekord"
      Work.find(theRecord.work_id).aka
    when "Medium"
      theRecord.identity_name
    else
      nil
    end
  end

  def expandStringArray(array, separator)
    # 文字列配列の内容を、その順に連結する
    result = ""
    sep = ""
    array.each do |term|
      result += sep + term.to_s
      sep = separator
    end
    return result
  end


  def showLabel(givenName)
    #puts(givenName)
    if givenName.present?
      fieldName = givenName.downcase.gsub("_id", "").gsub("_", "").gsub(" ", "")
    else
      fieldName = "?"
    end
    #puts(fieldName)
    case fieldName 
    # for Work
    when  "aka" then
      "通称"
    when "yomi" then
      "読み"
    when "isjapanese" then
      "邦画"
    when "originaltitle" then
      "原題"
    when "identifier" then
      "識別"
    when "seriesname" then
      "シリーズ"
    when "subtitle" then
      "副題"
    when "releasedate" then
      "公開年"
    when "tags" then
      "ノート"
    when "links" then
      "リンク"
    # for Participant
    when  "aka" then
      "通称"
    when "role" then
      "役割"
    when "desc" then
      "メモ"
    when "deceased" then
      "故人"
    when "birthday" then
      "生年月日"
    when "deathday" then
      "没年月日"
    when "realname" then
      "本名"
    when "businessname" then
      "活動名"
    # for Appreciation
    when "means" then
      "何で"
    when "sawday" then
      "観た日"
    when "evaluation" then
      "評価"
    when "memo" then
      "コメント"
    # for Rekord
    when "rekordedday" then
      "入手日"
    when "language" then
      "言語"
    when "superlanguage" then
      "字幕"
    when "playtime" then
      "時間"
    when "density" then
      "録画密度"
    when "condition" then
      "状態"
    when "mediumname" then
      "媒体識別"
    when "position" then
      "位置"
    # その他  
    when "id" then
      "id"
    when "work" then
      "作品"
    when "participant" then
      "人"
    when "user" then
      "ユーザ"
    when "add" then
      "追加"
    when "edit" then
      "変更"
    when "destroy" then
      "削除"
    when "show" then
      "照会"
    when "day" then
      "日付"
    # ログイン、サインイン用  
    when "ownername" then
      "オーナー名"
    when "username" then
      "ユーザ名"
    when "pincode" then
      "パスワード"
    when "genres" then
      "ジャンル"
    when "casting" then
      "キャスティング"

    else
        "❓??"
    end
  end

  def showRoleName(role)
    result = Role.label_for(role)
    if result.blank?
      result = ""
    end
    return result
  end


  def showLikeCheckBox(booleanVal)
    if booleanVal == true
      content_tag(:span) do
        concat(image_tag("checkedBoxMini.png", {:height => 15}))
      end
      # tag("img", {:src => "assets/checkedBoxMini.png", :width => "15", :height => "15"})
    else  
      content_tag(:span) do
        concat(image_tag("unCheckedBoxMini.png", {:height => 15}))
      end
      # tag("img", {:src => "assets/unCheckedBoxMini.png", :width => "15", :height => "15"})
    end
  end

  def showBoolean(bool)
    if bool == true
      return "√"
    else
      return ""
    end
  end


  def withAtag(url)
    #puts("#---- withAtag(url)")
    #puts(url)
    content_tag(:a, url, :href => url)
  end

  def textWithAtag(text, url)
    #puts("textWithAtag(text, url)")
    #puts(url)
    content_tag(:a, text, :href => url)
  end

  def withImageTag(url)
    if url.present?
      content_tag(:a, tag(:img, {:src => url, :height => 80}), :href => url)
    end
  end

  def withLinkIconTag(url)
    if url.present?
      content_tag(:a, :href => url) do
        concat(image_tag("linkIcon.png", {:height => 15}))
      end
    end
  end

  def withLinkTag(url)
    if url.present?
      content_tag(:a, :href => url)
    end
  end

  def showActorName(actorId)
    if actorId.present? && actorId != 0
      return Participant.where(:actor_id => actorId).first.aka
    else
      return "----"
    end
  end

  def showActorNameWithLinkTag(actorId)
    if actorId.present? && actorId != 0
#      return Participant.where(:actor_id => self.actor_id).first.aka
      participant = Participant.where(:actor_id => actorId).first
      tag.a participant.aka, href: "/participants/" + participant.id.to_s
      # <a href=attrHref>element</a> 
    else
      return "----"
    end
  end

  def showWorkAka(casting)
    # Castingが示す作品名を出力
    work = Work.find(casting.work_id)
    # return work.concateName
    return work.aka
  end

  def showWorkAkaWithLinkTagByCasting(casting)
    # Castingが示す作品名をリンク付きでタグ出力
    work = casting.work
    tag.a work.concateName, href: "/works/" + casting.work_id.to_s
  end
  
  def showWorkNameById(nameOrId) # 名前ならそのまま、数値なら作品名を表示する
    if nameOrId.to_s =~ /^[0-9]+$/ # 数値なら
      work = Work.find(nameOrId.to_i).concateName
    else
      return nameOrId
    end
  end

  def showWorkNameByIdWithTag(nameOrId) # 名前ならそのまま、数値なら作品名をリンク付きで表示する
    if nameOrId.to_s =~ /^[0-9]+$/ # 数値なら
      work = Work.find(nameOrId.to_i)
      # リンクも貼る
      tag.a work.concateName, href: "/works/" + nameOrId
    else
      return nameOrId
    end
  end


  def showCharacterName(casting)
    if casting.character_id.present? && casting.character_id != 0
      charName = casting.character.temp_part_name
      if charName.present?
        return "<" + charName + ">"
      end
    end
    return ""
  end

  def textAreaTag(sourceText, uniqueNr, kind)
    # <textarea id="bar"+uniqueNr name="" rows="1" cols="2" style="opacity: 0;">
    #   <%= sourceText %>
    # </textarea>
    content_tag(:textarea, sourceText, :id => "bar" + kind + uniqueNr.to_s, :name => "", :rows => "1", :cols => "2", :style => "opacity: 0;")
  end

  def copy2clipTag(sourceText, uniqueNr, kind)
    # <button class="clipboard-btn" data-clipboard-action="copy" data-clipboard-target="#bar"+uniqueNr>
    #   copy
    # </button>
    content_tag(:button, kind + "をコピー", {"class" => "clipboard-btn", "data-clipboard-action" => "copy", "data-clipboard-target" => "#bar" + kind + uniqueNr.to_s})
  end

  def putSimpleAtag(element, attrHref)
  end

  # 作品/人物名からWikipedia検索・Google画像検索・IMDb検索への直リンクを3本並べる。
  # かつてのCustom Search API連携(2027年に廃止予定)を、その場でAPIを叩かず
  # 検索結果ページへ直接ジャンプするだけの形に置き換えたもの。
  # imdbNameは洋画などIMDb向けに別名を渡したいときに指定(未指定ならnameを使う)。
  def showQuickLinksTag(name, imdbName = nil, extraKeyword = nil)
    return "" if name.blank?
    imdbName = imdbName.presence || name
    wikiQuery = extraKeyword.present? ? "#{name} #{extraKeyword}" : name
    wikipediaUrl = "https://ja.wikipedia.org/w/index.php?fulltext=1&search=" + ERB::Util.url_encode(wikiQuery)
    imageUrl = "https://www.google.com/search?tbm=isch&q=" + ERB::Util.url_encode(wikiQuery)
    imdbUrl = "https://www.imdb.com/find/?q=" + ERB::Util.url_encode(imdbName)

    content_tag(:div, class: "quick-links") do
      concat link_to("Wikipedia", wikipediaUrl, target: "_blank", rel: "noopener", class: "quicklink-button")
      concat link_to("画像検索", imageUrl, target: "_blank", rel: "noopener", class: "quicklink-button")
      concat link_to("IMDb", imdbUrl, target: "_blank", rel: "noopener", class: "quicklink-button")
    end
  end

  def getReferencer(thatdayId)
    result = ""

    part = Participant.where(:death_day_id => thatdayId).first
    if part.present?
      result += part.aka
    end
    part = Participant.where(:birth_day_id => thatdayId).first
    if part.present?
      result += part.aka
    end 

    work = Work.where(:release_date_id => thatdayId).first
    if work.present?
      result += work.aka
    end

    return result
    
  end

  def showThatday(thatDayId)
    if thatDayId.present? && thatDayId > 0
      theDay = Thatday.find(thatDayId)
      if theDay.certainly != UNSET
        return theDay.getThatday()
      end
    end
    return ""
  end

  def showThatdayWithJ(thatDayId)
    if thatDayId.present? && thatDayId > 0
      theDay = Thatday.find(thatDayId)
      if theDay.certainly != UNSET
        result = showThatday(thatDayId)
        year = Thatday.find(thatDayId).year
        if result.present? && year.present?
          result = result + "(" + Thatday.ad2japanYear(year) + ")"
        end
        return result
      end
    end
    return ""
  end

  def showDeathdayWithJ(deathDayId, birthDayId)
    result = showThatdayWithJ(deathDayId)
    birthThatday = Thatday.find(birthDayId)
    case birthThatday.certainly
    when YEAR_ONLY, YEAR_MONTH, EXACTLY then
      deathAge = birthThatday.getDeathAge(deathDayId)
      (result += " 享年" + deathAge.to_s + "歳") if result.present?      
    end
    return result
  end

  def showBirthdayWithJ(thatDayId, deceased)
    result = showThatdayWithJ(thatDayId)
    if !deceased # 故人でなければ
      birthThatDay = Thatday.find(thatDayId)
      fullAge = birthThatDay.getAge()
      (result += " " + fullAge.to_s + "歳") if result.present?
    end
    return result
  end

  def showWorkName(workId)
    if workId.present?
      return Work.find(workId).aka
    end
    return ""
  end

  def showWorkNameAkaSub(workId)
    result = ""
    if workId.present?
      work = Work.find(workId)
      result += work.aka
      if work.sub_title.present?
        result += " " + work.sub_title
      end
    end
    return result
  end



  def showWorkNameFullName(workId)
    result = ""
    if workId.present?
      work = Work.find(workId)
      result += work.aka
      if work.sub_title.present?
        result += " " + work.sub_title
      elsif work.identifier.present?
        result += " " + work.identifier
      end
    end
    return result
  end


  def showParticipantName(participantId)
    if participantId.present?
      return Participant.find(participantId).aka
    end
    return ""
  end

  def showPartiipantReflet(participanId)
    refletLink = nil
    if participanId.present?
      Relativelink.where(:participant_id => participanId).each do |link|
        if link.name == REFLET
          refletLink = link.url
        end
      end
    end 
    if refletLink.present?
      tag(:img, {:src => refletLink, :class => "reflet"})
    else
      tag(:img, {:src => "/images/preparingNow.png", :class => "reflet"})
    end
  end

  def showPartiipantRefletWithLink(participanId)
    refletLink = nil
    if participanId.present?
      Relativelink.where(:participant_id => participanId).each do |link|
        if link.name == REFLET
          refletLink = link.url
        end
      end
    end 
    if refletLink.present?
      content_tag(:a, tag(:img, {:src => refletLink, :class => "reflet"}), :href => refletLink)
    else
      tag(:img, {:src => "/images/preparingNow.png", :class => "reflet"})
    end
  end



  def showParticipantRefletThumb(refletUrl)
    if refletUrl.present?
      tag(:img, {:src => refletUrl, :class => "thumbreflet"})
    end
  end

  # Casting#getActorNameBothと同じロジックを、事前に作ったactor_id=>akaハッシュを
  # 使って求める(一覧画面でCasting.find+Participant.whereを1行ごとに呼ぶN+1を避けるため)
  def showActorNameBothFromHash(actorId, tempActorName, actor2Aka)
    result = ""
    if actorId.present? && actorId != 0
      result = actor2Aka[actorId].to_s
    end
    if tempActorName.present?
      result = "(" + tempActorName + ")"
    end
    return result
  end


  def showParticipantNameWithLinkTag(casting)
    # Castingが示す人物名をリンク付きでタグ出力
    participant = Participant.where(:actor_id => casting.actor_id).first
    tag.a participant.aka, href: "/participants/" + participant.id.to_s
  end

  def getParticipantByCasting(casting)
    # Castingが示す人物を返す
    return Participant.where(:actor_id => casting.actor_id).first
  end

  def showActorNameByCating(casting)
    if casting.actor_id.present?
      getParticipantByCasting(casting).aka
    else          
      casting.temp_actor_name
    end
  end

  def showWorkAkaWithLinkTag(work)
    if work.present?
      tag.a work.concateName, href: "/works/" + work.id.to_s
    end
  end

  def showSeriesInfoToSearch(seriesName, seriesSerial)
    # <%= content_tag(seriesName %>
    # /works/0/narrow?series_word=社長
    tag.a seriesName + "#" + seriesSerial, href: "/works/0/narrow?series_word=" + seriesName
  end

  def showWorkReflet(workId)
    refletLink = nil
    if workId.present?
      Relativelink.where(:work_id => workId).each do |link|
        if link.name == REFLET
          refletLink = link.url
        end
      end
    end 
    if refletLink.present?
      tag(:img, {:src => refletLink, :class => "reflet"})
    else
      tag(:img, {:src => "/images/preparingNow.png", :class => "reflet"})
    end
  end

  def showWorkRefletWithLink(workId)
    refletLink = nil
    if workId.present?
      Relativelink.where(:work_id => workId).each do |link|
        if link.name == REFLET
          refletLink = link.url
        end
      end
    end 
    if refletLink.present?
      content_tag(:a, tag(:img, {:src => refletLink, :class => "reflet"}), :href => refletLink)
    else
      tag(:img, {:src => "/images/preparingNow.png", :class => "reflet"})
    end
  end
  
  def showWorkRefletThumb(workId)
    refletLink = nil
    if workId.present?
      Relativelink.where(:work_id => workId).each do |link|
        if link.name == REFLET
          refletLink = link.url
        end
      end
    end 
    if refletLink.present?
      tag(:img, {:src => refletLink, :class => "thumbreflet"})
    end
  end

  def showAppButton(workId)
    # 点灯条件は自分が鑑賞済みのときだけ
    if  amIfamiliar?
      if Appreciation.where(:work_id => workId).where(:user_id => session[:amIfamiliar].to_i).size > 0
        # 常連なら自身のAppreciationがあるとき点灯
  #          tag("img", {:src => "/images/greenOn.png", :width=>"15px"})
        content_tag(:span, "◉", :style=> "color:green")
      else
  #          tag("img", {:src => "/images/greenOff.png", :width=>"15px"})
      end
    elsif amIowner?
      if Appreciation.where(:work_id => workId).where(:user_id => nil).size > 0
        # オーナーなら、Appreciationのuser_idがnilのとき点灯
  #          tag("img", {:src => "/images/greenOn.png", :width=>"15px"})
        content_tag(:span, "◉", :style=> "color:green")
      else
  #          tag("img", {:src => "/images/greenOff.png", :width=>"15px"})
  #          content_tag(:span, "◯", :style=> "color:green")
      end
    else
      # ビジターは常に滅灯
  #        tag("img", {:src => "/images/greenOff.png", :width=>"15px"})
  #        content_tag(:span, "◯", :style=> "color:green")
    end
  end

  def showRekButton(workId)
    if Rekord.where(:work_id => workId).size > 0
#        tag("img", {:src => "/images/redOn.png", :width=>"15px"})
      content_tag(:span, "◉", :style=> "color:red")
    else
#        tag("img", {:src => "/images/redOff.png", :width=>"15px"})
    end
  end

  def showAbbr(orgs, length)
    if orgs.blank?
      return ""
    end
    if orgs.size > length
      return orgs[0, length] + "..."
    else
      return orgs
    end
  end



  def selectLang(work)
    if work.is_japanese?
      return Lang::JA
    else
      return Lang::EN
    end
  end

  def selectSuperLang(work)
    if work.is_japanese?
      return nil
    else
      return Lang::JA
    end
  end



  private

    def showHourMin(minutes)
      result = ""
      hour = minutes / 60
      min = minutes.modulo(60)
      if hour > 0 
        result = hour.to_s + "時間"
      end
      result = result + min.to_s + "分"
      return result
    end

    def trOddBGcolor(i)
      if i.modulo(2) == 1 # even
        tag(:tr, {:bgcolor => "whitesmoke"}) # even
      else
        tag(:tr, {:bgcolor => "gainsboro"}) # odd
      end
    end

    # モデルWorkから移植
    def selectWorkByRecommend(previousWorkId, direction)
      # def self.selectByRecommend(previousWorkId, direction)
      case session[:recommendation]
      when Recommend::TOUCHED
        # 起動時(nil, nil)なら、updated_atが最近のもの
        if previousWorkId.blank?
          return Work.order(updated_at: :DESC).first
        end
        if direction == "prior"
          idsArray = Work.order(updated_at: :ASC).pluck(:id)
        else # next
          idsArray = Work.order(updated_at: :DESC).pluck(:id)
        end
      when Recommend::ID
        # created_at/updated_atは移行時の一括投入で大量に同一値なので、
        # 決定的な順序が保証できるidを使う(なんちゃって新着順)
        if session[:sortDirection] == Direction::DESC
          if previousWorkId.blank?
            return Work.order(id: :DESC).first
          end
          if direction == "prior"
            idsArray = Work.order(id: :ASC).pluck(:id)
          else # next
            idsArray = Work.order(id: :DESC).pluck(:id)
          end
        else # ASC(既定)
          if previousWorkId.blank?
            return Work.order(id: :ASC).first
          end
          if direction == "prior"
            idsArray = Work.order(id: :DESC).pluck(:id)
          else # next
            idsArray = Work.order(id: :ASC).pluck(:id)
          end
        end
      else # ALPHABETICAL(既定)
        # 一覧表(orderWorksByRecommend)と同じ列で揃える。
        # series_serial止まりだと、series_name/series_serialが両方空の作品同士が
        # 同点になり、一覧表とnext/priorで順序が食い違うことがあった。
        # 2026-08-29: 主キーをaka→yomiに変更(五十音インデックスがyomi基準に
        # なったため、リストの並び自体もyomi基準でないと整合しない)。akaは
        # yomiが同点のときのタイブレークとして残す。
        # 2026-09-12: yomi/aka列をCOLLATE "ja-x-icu"化したことで「ヴ」等の
        # 外来音混じり仮名も列の照合順序だけで自然な位置に並ぶようになった
        # ため、従来のtranslate(ヴ→ウ)によるソートキー変換は不要になり撤去。
        if session[:sortDirection] == Direction::DESC
          if previousWorkId.blank?
            return Work.order(yomi: :DESC).order(aka: :DESC).order(series_name: :DESC).order(series_serial: :DESC).order(sub_title: :DESC).first
          end
          if direction == "prior"
            idsArray = Work.order(yomi: :ASC).order(aka: :ASC).order(series_name: :ASC).order(series_serial: :ASC).order(sub_title: :ASC).pluck(:id)
          else # next
            idsArray = Work.order(yomi: :DESC).order(aka: :DESC).order(series_name: :DESC).order(series_serial: :DESC).order(sub_title: :DESC).pluck(:id)
          end
        else # ASC(既定)
          # 起動時(nil, nil)なら、yomi順で最初のもの
          if previousWorkId.blank?
            return Work.order(yomi: :ASC).order(aka: :ASC).order(series_name: :ASC).order(series_serial: :ASC).order(sub_title: :ASC).first
          end
          if direction == "prior"
            idsArray = Work.order(yomi: :DESC).order(aka: :DESC).order(series_name: :DESC).order(series_serial: :DESC).order(sub_title: :DESC).pluck(:id)
          else # next
            idsArray = Work.order(yomi: :ASC).order(aka: :ASC).order(series_name: :ASC).order(series_serial: :ASC).order(sub_title: :ASC).pluck(:id)
          end
        end
      end
      dbgLog("recommendation", session[:recommendation])
      dbgLog("direction", direction)
      dbgLog("idsArray", idsArray.inspect)
      dbgLog("previousWorkId", previousWorkId)
      # 
      idsArray.each_with_index do |item, index|
        #puts("item:" + item.to_s)
        #puts("index:" + index.to_s)
        if previousWorkId.to_i == item.to_i
          #puts("Hit!!!")
          #puts(item)
          nextIndex = index + 1
          (nextIndex = 0) if nextIndex >= idsArray.length
          #puts(Work.find(idsArray[nextIndex]).inspect)
          return Work.find(idsArray[nextIndex])
        end
      end
      return nil # 失敗
    end
  
    def orderWorksByRecommend()
      # def self.orderByRecommend()
      case session[:recommendation]
      when Recommend::TOUCHED
        works = Work.order(updated_at: :DESC)
      when Recommend::ID
        # なんちゃって新着順: created_atは移行時の一括投入で同一値が大量にあるため、idを使う
        works = Work.order(id: (session[:sortDirection] == Direction::DESC) ? :DESC : :ASC)
      else # ALPHABETICAL(既定)
        dir = (session[:sortDirection] == Direction::DESC) ? "DESC" : "ASC"
        works = Work.order(yomi: dir).order(aka: dir).order(series_name: dir).order(series_serial: dir).order(sub_title: dir)
      end
      return works
    end

    # モデルParticipantから移植
    def selectParticipantByRecommend(previousParticipantId, direction)
      # def self.selectByRecommend(previousParticipantId, direction)
      case session[:recommendation]
      when Recommend::TOUCHED
        # 起動時(nil, nil)なら、updated_atが最近のもの
        if previousParticipantId.blank?
          return Participant.order(updated_at: :DESC).first
        end
        if direction == "prior"
          idsArray = Participant.order(updated_at: :ASC).pluck(:id)
        else # next
          idsArray = Participant.order(updated_at: :DESC).pluck(:id)
        end
      when Recommend::ID
        if session[:sortDirection] == Direction::DESC
          if previousParticipantId.blank?
            return Participant.order(id: :DESC).first
          end
          if direction == "prior"
            idsArray = Participant.order(id: :ASC).pluck(:id)
          else # next
            idsArray = Participant.order(id: :DESC).pluck(:id)
          end
        else # ASC(既定)
          # 起動時(nil, nil)なら、idが最小のもの
          if previousParticipantId.blank?
            return Participant.order(id: :ASC).first
          end
          if direction == "prior"
            idsArray = Participant.order(id: :DESC).pluck(:id)
          else # next
            idsArray = Participant.order(id: :ASC).pluck(:id)
          end
        end
      else # ALPHABETICAL(既定)
        # 2026-08-29: 主キーをaka→yomiに変更(works側と同じ理由)。akaはタイブレーク。
        # 2026-09-12: yomi/aka列のICU化(works側と同じ理由)によりtranslate(ヴ→ウ)は不要、撤去。
        if session[:sortDirection] == Direction::DESC
          if previousParticipantId.blank?
            return Participant.order(yomi: :DESC).order(aka: :DESC).first
          end
          if direction == "prior"
            idsArray = Participant.order(yomi: :ASC).order(aka: :ASC).pluck(:id)
          else # next
            idsArray = Participant.order(yomi: :DESC).order(aka: :DESC).pluck(:id)
          end
        else # ASC(既定)
          # 起動時(nil, nil)なら、yomi順で最初のもの
          if previousParticipantId.blank?
            return Participant.order(yomi: :ASC).order(aka: :ASC).first
          end
          if direction == "prior"
            idsArray = Participant.order(yomi: :DESC).order(aka: :DESC).pluck(:id)
          else # next
            idsArray = Participant.order(yomi: :ASC).order(aka: :ASC).pluck(:id)
          end
        end
      end
      # 
      idsArray.each_with_index do |item, index|
        if previousParticipantId.to_i == item.to_i
          nextId = (index + 1).modulo(idsArray.length)
          return Participant.find(idsArray[nextId])
        end
      end
      #すっぽ抜けたらとりあえず
      return Participant.last

    end
  
    def orderParticipantsByRecommend()
      case session[:recommendation]
      when Recommend::TOUCHED
        participants = Participant.order(updated_at: "DESC")
      when Recommend::ID
        # なんちゃって新着順: created_atは移行時の一括投入で同一値が大量にあるため、idを使う
        participants = Participant.order(id: (session[:sortDirection] == Direction::DESC) ? :DESC : :ASC)
      else # ALPHABETICAL(既定)
        dir = (session[:sortDirection] == Direction::DESC) ? "DESC" : "ASC"
        participants = Participant.order(yomi: dir).order(aka: dir)
      end
      return participants
    end

    def showSetRecomm(choised)
      if choised == session[:recommendation]
        checked = "√ "
      else
        checked = "　"
      end
      content_tag(:a, checked + Recommend.label_for(choised), :href => setRecomm_path(choise: choised, returnTo: request.fullpath))
    end

    # 一覧表・個票の見出しに入れる「基準・向き ▲/▼」の表示。
    # お奨め順は向きの概念がないので、ラベルだけ返す(矢印は出さない)。
    def showRecommendHeading
      # works#homeを経ずに直接participantsなどへ来たセッションではまだ
      # session[:recommendation]が入っていないことがあるので、既定値で補う
      recommendation = session[:recommendation].presence || Recommend::TOUCHED
      label = Recommend.label_for(recommendation)
      return label if recommendation == Recommend::TOUCHED

      directionLabel = Direction.label_for(session[:sortDirection].presence || Direction::ASC)
      arrow = (session[:sortDirection] == Direction::DESC) ? "▼" : "▲"
      content_tag(:span) do
        concat(label + "・" + directionLabel + " ")
        concat(link_to(arrow, toggleDirection_path(returnTo: request.fullpath)))
      end
    end

    def showGenre(tags)
      return tags.split(/ /)[0]
    end

    def getGenresWithSeparator()
      result = ""
      Global::GenreList.each do |genre|
        result += "#" + genre
      end
      return result
      # #Action#Adult#Adventure#Animation#Comedy#Crime#Documentary#Drama#Fantasy#Historical#Horror#Investigation#Music#Mystery#Romance#Sci-Fi#Thriller#TV#War#Western#時代劇
    end

    # def showCastsByCasting(workId)
    #   result = ""
    #   separator = ""
    #   # Casting.where(:work_id => workId).order(credit_order: "ASC").order(id: "ASC").each do |casting|
    #   Casting.each_by_credit_order(workId) do |casting|
    #     result += separator
    #     if casting.actor_id.present?
    #       result += showActorName(casting.actor_id)
    #     else
    #       result += casting.temp_actor_name
    #     end
    #     characterName = casting.getTempParName()
    #     if characterName.present?
    #       result += "[" + characterName + "]"
    #     end
    #     separator = ", "
    #   end
    #   return result
    #   # <a>actorName</a>|tempActorName [[characterName]],.....
    # end

    def pageLineCounter(activeRecords, i)
      return activeRecords.offset + i
    end

    def lineCounter(activeRecords, request, i)
      if request.present? && request.include?("DESC")
        return (activeRecords.count - i + 1)
      else
        return i
      end
    end

    def showFlashNiftyWordsTag(work)
      # その人のいくつかのセリフをランダムに一個選び
      # ときどき・・・確率8割ぐらいで
      # nifty_words = #セリフ@場面$作品名
      if work.present? && rand(1..10) <= 8
        candidates = Array.new
        Casting.each_by_credit_order(work.id) do |casting|
          character = Character.find(casting.character_id)
          if character.nifty_words.present?
            character.getNiftyWordList().each do |sentence|
              # [#]word@context$work_name
              if sentence.present? && sentence[:word].present? 
                if sentence[:work_name].present?
                  workAkaPhrase = "映画「" + showWorkNameById(sentence[:work_name]) + "」で、"
                else
                  workAkaPhrase = ""
                end
                if sentence[:context].present?
                  context = content_tag(:div,
                                      character.temp_part_name+ "は" + 
                                      workAkaPhrase  +   
                                      sentence[:context] + "、.....")
                else
                  context = content_tag(:div, character.temp_part_name+ "は、....." )
                end
                context = context.concat(
                  tag(:br)
                )                                    
                letter = content_tag(:font,
                  sentence[:word],
                  :size => "+1")
                candidates.push(context.concat(letter))
              end
            end
          else
          end          
        end
        count = candidates.count
        if count > 0
          index = rand(1..count)
          return candidates[index-1]
        else
          return tag(:br)
        end
      end
    end

    def showEachNiftyWordTag(niftyWords)
      result = tag(:p)
      if niftyWords.present?
        niftyWords.split(SEPARATOR_SENTENCE).each do |sentence|
          if sentence.present?
            aLine = sentence.split(SEPARATOR_WORK_AKA) # "#"
            if aLine[1].present?
              workAkaPhrase = "映画「" + showWorkNameById(aLine[1]) + "」で、"
            else
              workAkaPhrase = ""
            end          
            term = aLine[0].split(SEPARATOR_CONTEXT) # "@"
            if term[1].present?
              context = term[1]
            else
              context = ""
            end
            context += "、" if context.present?
            # workAkaPhrase : 作品名
            # context : @で説明する状況
            word = term[0].to_s # セリフ


            result.concat(
              content_tag(:span,
                "・" + workAkaPhrase + context)
            )
            result = result.concat(
              tag(:br)
            )  
            result.concat(
              content_tag(:span,
                "「" + word + "」")
            )
            result = result.concat(
              tag(:br)
            )  
          end                  
        end
      else
        result.concat( 
          content_tag(:div,
            "(書き留められたものはありません)",
            :align => "center"
          )
        )
      end
      return result
    end

    def flashNewLinesTag(max)
      limit = rand(1..max)
      result = tag(:br)
      limit.times do 
        result.concat(
          tag(:br)
        )
      end
      return result

    end


end
