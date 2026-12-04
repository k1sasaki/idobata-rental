class ParticipantsController < ApplicationController
  before_action :set_participant, only: [:show, :edit, :update, :destroy]
  before_action :check_areYouOwner, only: [:new, :handover, :create, :edit, :update, :destroy]

  def home
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    dbgLog("session[:recommendation]", session[:recommendation])

    if Participant.count == 0
      # 人物が一人もいないなら、人物一覧へ
      @participant = Participant.none
      render 'index'
    else
      # 何人かいるなら、並び順に従って一人選んで
      @participant = selectParticipantByRecommend(nil, nil)
      # その人物のリンクを持って
      @relativelinks = Relativelink.where(:participant_id => @participant.id)
      render :action => "show"
    end
  end


  def next
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    previousParticipantId = params[:participant_id]
    direction = params[:direction]
    @participant = selectParticipantByRecommend(previousParticipantId, direction)
    dbgLog("@participant", @participant.inspect)
    @relativelinks = Relativelink.where(:participant_id => @participant.id)

    
    #flash[:notice] = "次はこれ!"
    #    render :template => "shared/searchFrame"
    render :action => "show"
  end

  # GET /participants
  # GET /participants.json
  def index
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # 並びはrecommendationに従う(列見出しの▲▼によるidASC等のrequest切替は廃止)
    @participants = orderParticipantsByRecommend().paginate(page: params[:page], per_page: LINE_LIMIT10)
    # 表示中の人物ぶんの出演作をまとめて1回で取得し、actor_idごとにグルーピングしておく
    # (以前は1人ごとにCasting.each_by_work_orderを呼んでおりN+1になっていた)
    @castingsByActorId = buildCastingsByActorId(@participants)
    # 表示中の人物ぶんの誕生日・没日、リフレット画像URLもまとめて1回で取得しておく
    # (以前はThatday.find/Relativelink.whereを1人ずつ呼んでおりN+1だった)
    @thatdaysById = buildThatdaysById(@participants)
    @refletUrlByParticipantId = buildRefletUrlByParticipantId(@participants)
    # Castingで、Actorを指していないものを取り出す。常に仮俳優名の昇順で
    @castingWithTempActors = Casting.where.not(:temp_actor_name => nil).where.not(:temp_actor_name => "").includes(:work, :character).order(temp_actor_name: "ASC").paginate(page: params[:temp_page], per_page: LINE_LIMIT10)
    render :layout => "layouts/listLayout"    
  end

  def skipread
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)

    targetChar = params[:target][0]
    dbgLog("targetChar", targetChar)
    targetPage = pageForTargetChar(targetChar)
    dbgLog("targetPage", targetPage)
    redirect_to participants_path(:page => targetPage)
  end

  # 2026-09-01: works_controller.rbと同じ理由・同じ設計(頭出し欄は辞書順の
  # ときしかダイアログに出さないので、ここでもsession[:recommendation]は
  # 書き換えない)。
  def pointAt
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)

    targetYomi = Yomi.toKatakana(params[:yomi_word])
    dbgLog("targetYomi", targetYomi)
    targetPage = pageForTargetChar(targetYomi)
    dbgLog("targetPage", targetPage)
    redirect_to participants_path(:page => targetPage)
  end


  # GET    /participants/:participant_id/narrow(.:format)
  def narrow
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    if params[:aka_word].present?
      target = "%" + params[:aka_word].downcase + "%"
      @participants = Participant.where('LOWER(aka) LIKE ?', target).order(aka: "ASC").paginate(page: params[:page], per_page: LINE_LIMIT10)
      dbgLog("@participants", @participants.inspect)
      # Workを参照しているCastingでActorを指していないものを取り出し、そのtemp_actor_nameにヒットするもの
      @castingWithTempActors = Casting.where.not(:temp_actor_name => nil)
                                 .where.not(:temp_actor_name => "")
                                 .where('LOWER(temp_actor_name) LIKE ?', target)
                                 .order(temp_actor_name: "ASC").paginate(page: params[:temp_page], per_page: LINE_LIMIT10)
      @aka_word = params[:aka_word]
    elsif params[:desc_word].present?
      target = "%" + params[:desc_word].downcase + "%"
      @participants = Participant.where('LOWER("desc") LIKE ?', target).order(aka: "ASC").paginate(page: params[:page], per_page: LINE_LIMIT10)
      dbgLog("@participants", @participants.inspect)
      # 空のCasting
      @castingWithTempActors = Casting.none.paginate(page: params[:temp_page], per_page: LINE_LIMIT10)
      @desc_word = params[:desc_word]      
    elsif params[:works_word].present?
      keyword = params[:works_word]
      target = "%" + keyword.downcase + "%"
      if keyword.start_with?("<")
        # 役名で絞り込む
        # keywordの前後の<>を外しておく
        keyword = keyword.gsub(/<|>/, "")
        # ParticipantとCastingをactor_idでJOINして
        query = "SELECT
                  participants.id, participants.aka, participants.desc, participants.deceased, participants.birth_day_id, participants.death_day_id, participants.actor_id, castings.work_id, castings.character_id 
                  FROM participants INNER JOIN castings ON participants.actor_id = castings.actor_id
                  WHERE castings.work_id IS NOT NULL
              "
        arrayTempParticipants = Participant.find_by_sql(query)
        # castingsから示される配役名にヒットすれば、該当paticipantとして取り出す      
        # character.idをキーとして、配役名を求めるハッシュを作る
        character2Name = Character.buildId2Name()
        arrayParticipants = Array.new
        arrayTempParticipants.each do |tempParticipant|
          if tempParticipant.character_id.present? && tempParticipant.character_id != 0 
            if character2Name[tempParticipant.character_id].downcase.include?(keyword.downcase)
              arrayParticipants.push(tempParticipant)
            end
          end
        end
        # それをParticipantのActiveRecordとして返す
        @participants = Participant.where(id: arrayParticipants.map{ |item| item.id }).order(aka: "ASC").paginate(page: params[:page], per_page: LINE_LIMIT10)
        @works_word = params[:works_word]

      else
        # 作品名で絞り込む
        # ParticipantとCastingをactor_idでJOINして
        query = "SELECT
                  participants.id, participants.aka, participants.desc, participants.deceased, participants.birth_day_id, participants.death_day_id, participants.actor_id, castings.work_id
                  FROM participants INNER JOIN castings ON participants.actor_id = castings.actor_id
                  WHERE castings.work_id IS NOT NULL
              "
        arrayTempParticipants = Participant.find_by_sql(query)
        # それが示すworksでakaがヒットするものだけを配列として取り出し      
        arrayParticipants = Array.new
        arrayTempParticipants.each do |tempParticipant|
          dbgLog("tempParticipant", tempParticipant.inspect)  
          if Work.find(tempParticipant.work_id).aka.downcase.include?(keyword.downcase)
            arrayParticipants.push(tempParticipant)
          end
        end
        # それをParticipantのActiveRecordとして返す
        @participants = Participant.where(id: arrayParticipants.map{ |item| item.id }).order(aka: "ASC").paginate(page: params[:page], per_page: LINE_LIMIT10)
        dbgLog("@participants", @participants.inspect)
        @works_word = params[:works_word]
      end

      # CastingとWorkをOUTER JOINして、actor_idが無効なもののうち、
      # 　　castings.temp_work_nameとworks.akaのどちらかがヒットしたCastingを出力
      query = "SELECT 
                castings.id, castings.temp_work_name, castings.work_id, castings.character_id, castings.actor_id, castings.temp_actor_name
                FROM castings LEFT OUTER JOIN works ON castings.work_id = works.id 
                WHERE castings.temp_actor_name IS NOT NULL AND (LOWER(castings.temp_work_name) LIKE ? OR LOWER(works.aka) LIKE ?)
                "
      arrayTempCastings = Casting.find_by_sql([query, target, target])

      @castingWithTempActors = Casting.where(id: arrayTempCastings.map{ |item| item.id }).order(temp_actor_name: "ASC").paginate(page: params[:temp_page], per_page: LINE_LIMIT10)


    else
      @participants = orderParticipantsByRecommend().paginate(page: params[:page], per_page: LINE_LIMIT10)
      # Workを参照しているCastingで、Actorを指していないものを取り出す
      @castingWithTempActors = Casting.where.not(:temp_actor_name => nil).where.not(:temp_actor_name => "").order(temp_actor_name: "ASC").paginate(page: params[:temp_page], per_page: LINE_LIMIT10)
    end
    @castingsByActorId = buildCastingsByActorId(@participants)
    @thatdaysById = buildThatdaysById(@participants)
    @refletUrlByParticipantId = buildRefletUrlByParticipantId(@participants)
    render :action => "index", :layout => "layouts/listLayout"    
  end

  # GET /participants/1
  # GET /participants/1.json
  def show
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    dbgLog("@participant", @participant.inspect)
    @relativelinks = Relativelink.where(:participant_id => @participant.id)
    if @participant.blank?
      redirect_to new_participant_path
    end
  end

  # GET /participants/new
  def new
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    @participant = Participant.new
    # Works#showから来ると、params:= {"name"=>"ポール・ニューマン[ヘンリー]", "work_id"=>"3"}
    @handover = Hash.new
    if params[:name].present?
      pName = params[:name].split(/\[|\]/)
      @handover[:name] = pName[0]
      # ここはnameプリセットもしておく
      @participant.aka = pName[0]
    end
    if params[:work_id].present?
        work = Work.find(params[:work_id].to_i)
      if pName[1].present?
        @handover[:workName] = work.aka + " " + work.sub_title + "<" + pName[1] + ">"
      else
        @handover[:workName] = work.aka + " " + work.sub_title
      end
    end 
    # 没年月日を組み立てておく。新規なのですべてnil
    @death_day = takeOutThatday(Useday::DEATH_DAY, @participant.death_day_id)
    # 生年月日を組み立てる
    @birth_day = takeOutThatday(Useday::BIRTH_DAY, @participant.birth_day_id)
  end

  # GET    /participants/:participant_id/handover(.:format)
  def handover
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"casting_id"=>"37", "name"=>"エドワード・ノートン", "work_id"=>"17"}
    # @handoverとして、人名、casting_id(これはhidden_fieldとしてcreateに渡るようにしておく)を渡す。
    @handover = Hash.new
    @handover[:name] = params[:name]
    @handover[:casting_id] = params[:casting_id]
    @handover[:work_id] = params[:work_id]
    # newアクション画面をrenderする
    @participant = Participant.new
    # ここはnameプリセットもしておく
    @participant.aka = params[:name]

    # 没年月日を組み立てておく。新規なのですべてnil
    @death_day = takeOutThatday(Useday::DEATH_DAY, @participant.death_day_id)
    # 生年月日を組み立てる
    @birth_day = takeOutThatday(Useday::BIRTH_DAY, @participant.birth_day_id)

    render :action => "new"
    
  end


  # GET /participants/1/edit
  def edit
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # 没年月日を組み立てる
    @death_day = takeOutThatday(Useday::DEATH_DAY, @participant.death_day_id)
    # 生年月日を組み立てる
    @birth_day = takeOutThatday(Useday::BIRTH_DAY, @participant.birth_day_id)
    dbgLog("@birth_day", @birth_day.inspect)
  end





  # POST /participants
  # POST /participants.json
  def create
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"participant"=>
    #               {"aka"=>"ハル・ベリー", "desc"=>"", "deceased"=>"0", "casting_id"=>"118"}, 
    #           "deathday_year"=>"", "deathday_month"=>"", "deathday_day"=>"", "birthday_year"=>"", "birthday_month"=>"", "birthday_day"=>"", 
    #           "death_day_id"=>"2368", "birth_day_id"=>"2369","commit"=>"登録・編集", "controller"=>"participants", "action"=>"create"}
    @participant = Participant.new(participant_params)
    deathDayId = params[:death_day_id].to_i
    birthDayId = params[:birth_day_id].to_i
    # 
    # :casting_id もパラメータとして許可しておく
    params.require(:participant).permit(:casting_id)
    
    # akaが空なら、入れ直しさせる
    if params[:participant][:aka].blank?
      redirect_to new_participant_path, alert: '通称が空です!' 
      return
    end

    if params[:commit] == "登録・編集"
      # 2026-08-31: 「同名を確認する」ボタンを経ずに直接「登録・編集」を
      # 押した場合、重複チェックを一切通らずに新規Actor/Participantが
      # できてしまうバグがあった(実例:ヒュー・グラントが2重登録)。
      # ボタンによらず、完全一致の重複だけは必ず確認する。同姓同名の
      # 別人であれば、確認画面の「新たに作る」から続行できる。
      # confirm()は@participantを(確認対象の既存レコード表示用に)
      # 上書きしてしまうため、退避して戻す。
      newParticipant = @participant
      confirm()
      if @matchedNames.size > 0
        render template: "participants/confirm"
        return
      end
      @participant = newParticipant

      # Actor作成・Casting紐づけ・Participant保存を一体の操作として
      participantSaved = false
      ActiveRecord::Base.transaction do
        if params[:participant][:casting_id].present? # Work#showからのcasting_idがあれば
          # 新しいActorを作る
          actor = Actor.create!
          # Castingを取り出し、作ったActorを参照させ
          castingId = params[:participant][:casting_id]
          dbgLog("castingId", castingId)
          casting = Casting.find(castingId.to_i)
          casting.actor_id = actor.id
          # Castingの仮俳優名はnilとする
          casting.temp_actor_name = nil
          # Castingを保存する
          casting.save!
          # Participantにもセット
          @participant.actor_id = actor.id
        else  # そうでなければ俳優の初期登録として
          @participant.actor_id = 0 # 俳優のみ特別。全職なら各モデルcreateでのコールバックで
        end
        # 没年、引継ぎ
        @participant.death_day_id = resetDate(Useday::DEATH_DAY, "deathday", deathDayId, params)
        # 生年月日や誕生日、引継ぎ
        @participant.birth_day_id = resetDate(Useday::BIRTH_DAY, "birthday", birthDayId, params)
        # Thatday参照項目はすべて設定しておく
        participantSaved = @participant.save
        # saveがfalse(バリデーション失敗)のときも、上のActor/Castingを道連れにロールバックする
        raise ActiveRecord::Rollback unless participantSaved
      end
      respond_to do |format|
        if participantSaved
          format.html { redirect_to @participant, notice: '人物を追加しました' }
          format.json { render :show, status: :created, location: @participant }
        else
          format.html { render :new }
          format.json { render json: @participant.errors, status: :unprocessable_entity }
        end
        # 没年月日に抹消指示があったときは、その日付の値を空に
        if params[:participant][:delete_required_death] == "1"
          deathDate = Thatday.find(@participant.death_day_id)
          deathDate.initAndSave(Useday::DEATH_DAY)
        end
        # 生年月日に抹消指示があったときは、その日付の値を空に
        if params[:participant][:delete_required_birth] == "1"
          birthDate = Thatday.find(@participant.birth_day_id)
          birthDate.initAndSave(Useday::BIRTH_DAY)
        end
        # 
      end
    else
      # 同名候補の確認
      confirm()
      render template: "participants/confirm"
      return
    end
  end

  # PATCH/PUT /participants/1
  # PATCH/PUT /participants/1.json
  def update
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"participant"=>
    #               {"aka"=>"ピアース・ブロスナン", "desc"=>"6代目ボンド", "deceased"=>"0"}, 
    #           "deathday_year"=>"", "deathday_month"=>"", "deathday_day"=>"", "birthday_year"=>"", "birthday_month"=>"", "birthday_day"=>"", 
    #           "death_day_id"=>"2370", "birth_day_id"=>"2371", "commit"=>"登録・編集", "controller"=>"participants", "action"=>"update", "id"=>"30"}
    if params[:commit] == "登録・編集"
      # 没年、入力あればセット
      resetDate(Useday::DEATH_DAY, "deathday", @participant.death_day_id, params)

      # 没年が有効なら故人フラグをtrueとする
      @participant.death_day_id = resetDate(Useday::DEATH_DAY, "deathday", @participant.death_day_id, params)
      dbgLog("@participant.death_day_id", @participant.death_day_id)
      if Thatday.find(@participant.death_day_id).certainly != UNSET
        @participant.deceased = true
        params[:participant][:deceased] = true
      end  

      # 生年月日や誕生日の入力あればセット
      # 初期設定漏れを救済・・・ずっと日付が入らないことがあるので残すしかない
      if @participant.birth_day_id.blank?
        theDay = Thatday.new
        theDay.initAndSave(Useday::BIRTH_DAY)
        @participant.birth_day_id = theDay.id
        @participant.save!
      end
      resetDate(Useday::BIRTH_DAY, "birthday", @participant.birth_day_id, params)
      dbgLog("@participant.birth_day_id...after resetDate()", @participant.birth_day_id)

      respond_to do |format|
        dbgLog("participant_params...before update", participant_params)
        if @participant.update(participant_params)
          format.html { redirect_to @participant, notice: '人物情報を変更しました' }
          format.json { render :show, status: :ok, location: @participant }
          # 没年月日に抹消指示があったときは、その日付の値を空に
          if params[:participant][:delete_required_death] == "1"
            deathDate = Thatday.find(@participant.death_day_id)
            deathDate.initAndSave(Useday::DEATH_DAY)
          end
          # 生年月日に抹消指示があったときは、その日付の値を空に
          if params[:participant][:delete_required_birth] == "1"
            birthDate = Thatday.find(@participant.birth_day_id)
            birthDate.initAndSave(Useday::BIRTH_DAY)
          end
          # 
        else
          format.html { render :edit }
          format.json { render json: @participant.errors, status: :unprocessable_entity }
        end
      end
    else
      # 同名候補の確認
      confirm()
      render template: "participants/confirm"
      return
    end
  end

  # DELETE /participants/1
  # DELETE /participants/1.json
  def destroy
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # 念のため再チェック
    if @participant.isDeletable?
      # 参照しているActorがあれば削除
      if @participant.actor_id.present? && @participant.actor_id != 0   
        # theActor = Actor.where(:id => @participant.actor_id).first 
        # if theActor.present?
        #   theActor.destroy 
        # end
        Actor.find(@participant.actor_id).destroy
      end
      # Thatday(誕生日、没年日)があれば、削除(Thatdayから基準日の参照があればそれも)
      if @participant.birth_day_id.present?
        birthday = Thatday.find(@participant.birth_day_id)
        birthday.voidBasedday()
        birthday.destroy
      end
      #
      if @participant.death_day_id.present?
        deathday = Thatday.find(@participant.death_day_id)
        deathday.voidBasedday()
        deathday.destroy
      end
      # 参照されている全RelativeLinkを削除
      Relativelink.where(:participant_id => @participant.id).destroy_all
      # そしてParticpantを削除
      @participant.destroy
      respond_to do |format|
        format.html { redirect_to participants_url, notice: @participant.aka + 'についての情報を一括、削除しました!' }
        format.json { head :no_content }
      end
    else
      redirect_to participants_url, alert: @participant.aka + 'は、まだ参照されています!'
    end
  end

  private

    # GET    /participants/:participant_id/decide(.:format)
    def confirm
      dbgTitle(controller_name, action_name, "enter")    
      dbgLog("params", params)
      if params[:id].present?
        @participant = Participant.find(params[:id].to_i)
      else
        @participant = nil
      end
      @paramName = params[:participant][:aka]
      castingId = params[:participant][:casting_id]
      if castingId.present?
        @casting = Casting.find(castingId.to_i)
        @work = Work.find(@casting.work_id)
      else
        @casting = nil
      end
      # 完全にマッチする候補名とそのid
      @matchedNames = Hash.new
      Participant.order(aka: "ASC").each do |participant|
        akaNrml = participant.aka.gsub(/[ 　]/, "")
        nameNrml = @paramName.gsub(/[ 　]/, "")
        if nameNrml == akaNrml
          @matchedNames[participant.aka] = participant.id
        end
      end
      # 類似候補名とそのid
      @likedNames = Hash.new
      Participant.order(aka: "ASC").each do |participant|
        ####英語なら半角小文字にして、スペース前後で分けたい。以下は日本語モード
        # =~ /^[0-9A-Za-z]+$/ こんな感じで判定かな
        ####カタカナは全角必須。半角->全角変換はしない
        # 準備。空白を除去し、
        akaNrml = participant.aka.gsub(/[ 　]/, "")
        nameNrml = @paramName.gsub(/[ 　]/, "")

        givenName = nameNrml.split(/・/)[0]
        familyName = nameNrml.split(/・/)[1]
        myoji = nameNrml[0..1]

        if akaNrml.start_with?(@paramName)
          # @paramNameを前方一致のキーワードとみなして、akaと曖昧一致するか
          @likedNames[participant.aka] = participant.id
        elsif givenName.present? && akaNrml.include?(givenName)
          # @paramNameを"・"で分割した最初の部分が、akaと曖昧一致するか
          @likedNames[participant.aka] = participant.id
        elsif familyName.present? && akaNrml.include?(familyName)
          # @paramNameを"・"で分割した最後の部分が、akaと曖昧一致するか
          @likedNames[participant.aka] = participant.id
        elsif myoji.present? && akaNrml.start_with?(myoji)
          # @paramNameの先頭2文字が、akaと前方一致するか
          @likedNames[participant.aka] = participant.id
        end
      end
    end


    def select_participant
      if params[:participant_id].present?
        participantId = params[:participant_id].to_i
      else
        # 並び順に従うべき
        # participantId = Participant.last.id
        @participant = selectParticipantByRecommend(nil, nil)
      end
      @participant = Participant.find(participantId)
    end

    # 旧binarySearchByTargetAsc(2026-08-28廃止、works_controller.rbと同じ理由)。
    # DBに直接ランクを聞くこの方式なら、Rubyの比較とDB照合順序のズレによる
    # 誤動作もoff-by-oneも原理的に起きない。
    def pageForTargetChar(targetChar)
      dbgTitle(controller_name, action_name, "pageForTargetChar enter")
      dbgLog("targetChar", targetChar)
      # 2026-08-29: aka→yomi基準に変更(works_controller.rbと同じ理由)。
      # 降順のときのランク計算もworks_controller.rbと同じ理由で反転。
      # 2026-09-12: yomi列をCOLLATE "ja-x-icu"化したことで「ヴ」等を含む
      # 自由入力でも列の照合順序だけで正しく比較できるようになったため、
      # 従来のtranslate(ヴ→ウ)による左右辺の変換は不要になり撤去。
      if session[:sortDirection] == Direction::DESC
        rank = Participant.where("yomi > ?", targetChar).count
      else
        rank = Participant.where("yomi < ?", targetChar).count
      end
      dbgLog("rank", rank)
      return (rank / LINE_LIMIT10.to_f).floor + 1
    end

    def buildCastingsByActorId(participants)
      actorIds = participants.map(&:actor_id).select { |id| id.present? && id != 0 }
      return Casting.where(:actor_id => actorIds).includes(:work, :character)
        .order(:work_order, :id).group_by(&:actor_id)
    end

    def buildThatdaysById(participants)
      thatdayIds = participants.flat_map { |p| [p.birth_day_id, p.death_day_id] }.compact
      return Thatday.where(:id => thatdayIds).index_by(&:id)
    end

    def buildRefletUrlByParticipantId(participants)
      return Relativelink.where(:participant_id => participants.map(&:id), :name => REFLET)
        .index_by(&:participant_id).transform_values(&:url)
    end

    # Use callbacks to share common setup or constraints between actions.
    def set_participant
      if params[:id].to_i == 0 || params[:id].blank?
        @participant = selectParticipantByRecommend(nil, nil)
      else
        @participant = Participant.find(params[:id])
      end
    end

    # Only allow a list of trusted parameters through.
    def participant_params
      # :handover もパラメータとして追加
      params.require(:participant).permit(:aka, :yomi, :desc, :deceased, :birth_day_id, :death_day_id, :real_name_id, :business_name_id, :work_id, :actor_id)
    end
end
