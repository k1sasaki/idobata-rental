class WorksController < ApplicationController
  before_action :set_work, only: [:show, :edit, :update, :destroy]
  before_action :check_areYouOwner, only: [:new, :handover, :edit, :create, :update, :destroy]

  def home
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    dbgLog("session[:recommendation]", session[:recommendation])


    (session[:recommendation] = Recommend::TOUCHED) if session[:recommendation].blank?
    (session[:sortDirection] = Direction::ASC) if session[:sortDirection].blank?

    # 高速化用ハッシュ群
    # Castingで、Workを指しておらず、temp_work_nameのあるものをその昇順で
    @castingWithTempWorks = Casting.where(:work_id => nil).order(temp_work_name: "ASC")
    # 作品から媒体名(....で複数表示付き)を求めるハッシュ
    @work2MediumName = Rekord.buildWorkId2MediumName()
    # 作品から人物名、役名の並び、を求めるハッシュ
    @work2NameList = Work.buildWorkId2NameList()
    # actor.idをキーとしてparticipant.akaを牽けるハッシュを作っておく
    @actor2Participant = Participant.buildActorId2Participant


    if Vault.count == 0
      flash[:notice] = "ヘルプメニューから、サインインしましょう!"
      @works = orderWorksByRecommend.paginate(page: params[:page], per_page: LINE_LIMIT10)
      render :action => "index"
    elsif Work.count == 0
      flash[:notice] = "さぁ、まず一件、追加してみましょう!"
      @works = orderWorksByRecommend.paginate(page: params[:page], per_page: LINE_LIMIT10)
      render :action => "index"
    else
      select_work
      @participantNames = Casting.getParticipantNameList(@work.id)
      @relativelinks = Relativelink.where(:work_id => @work.id)
      render :action => "show"
    end
  end

  def next
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)
    previousWorkId = params[:work_id]
    direction = params[:direction]
    @work = selectWorkByRecommend(previousWorkId, direction)
    @participantNames = Casting.getParticipantNameList(@work.id)

    @relativelinks = Relativelink.where(:work_id => @work.id)
    #flash[:notice] = "次はこれ!"
    #    render :template => "shared/searchFrame"
    render :action => "show"
  end

  def setRecommendation
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)
    # ALPHABETICAL
    # TOUCHED
    # ID
    dbgLog("params[:choise]", params[:choise])
    session[:recommendation] = params[:choise]
    # 基準を切り替えたら、向きは昇順に戻しておく(降順を引き継ぐと紛らわしいので)
    session[:sortDirection] = Direction::ASC

    # 今いたページ(作品一覧/人物一覧など)に戻す。
    # redirect_backはRefererに頼るので、矢印の連打で「今いる場所」が
    # toggleDirection自身になり無限ループすることがあった。
    # リンク側から明示的にreturnToを渡す方式にする。
    redirect_to safeReturnTo, :notice => "並び順を変更しました"
  end

  def toggleSortDirection
    dbgTitle(controller_name, action_name, "enter")
    session[:sortDirection] = Direction.flip(session[:sortDirection].presence || Direction::ASC)
    redirect_to safeReturnTo, :notice => "並び順を変更しました"
  end

  # vaults_controller.rbから移動(2026-08-28)。認証(オーナー/PIN)とは無関係な
  # 汎用セッション操作なので、認証専業のVaultsControllerから切り離した。
  def toggleDebug
    dbgTitle(controller_name, action_name, "enter")
    if session[:debugMode] == "_"
      session[:debugMode] = "^"
    else
      session[:debugMode] = "_"
    end
    dbgLog("session[:debugMode]", session[:debugMode])
    redirect_to safeReturnTo # no notify
  end

  def resetSession
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)
    reset_session
    redirect_to root_path, alert: 'セッションを破棄しました!!'
  end

  # 新規/編集フォームで、通称(aka)欄からフォーカスが外れたときにAjaxで
  # 呼ばれ、MeCabによる読みの推定値を返す(works/participants共用)。
  def yomiPreview
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)
    render json: { yomi: Yomi.generate(params[:text]) }
  end


  # GET /works
  # GET /works.json
  def index
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)

    # 並びはrecommendationに従う(列見出しの▲▼によるidASC等のrequest切替は廃止)
    @works = orderWorksByRecommend.paginate(page: params[:page], per_page: LINE_LIMIT10)

    # Castingで、Workを指しておらず、temp_work_nameのあるものをその昇順で
    @castingWithTempWorks = Casting.where(:work_id => nil).order(temp_work_name: "ASC")
    # 作品から媒体名(....で複数表示付き)を求めるハッシュ
    @work2MediumName = Rekord.buildWorkId2MediumName()
    # 作品から人物名、役名の並び、を求めるハッシュ
    @work2NameList = Work.buildWorkId2NameList()
    # actor.idをキーとしてparticipant.akaを牽けるハッシュを作っておく
    @actor2Participant = Participant.buildActorId2Participant

    render :layout => "layouts/listLayout"    
  end

  def skipread
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)

    targetChar = params[:target][0]
    dbgLog("targetChar", targetChar)
    targetPage = pageForTargetChar(targetChar)
    dbgLog("targetPage", targetPage)
    redirect_to works_path(:page => targetPage)
  end

  # 2026-09-01: 検索ダイアログの「頭出し」欄から。yomi基準で該当順位に
  # 近いページへジャンプする(pageForTargetCharは1文字前提ではなく単なる
  # 文字列比較なので、任意の長さの読みをそのまま渡せる)。
  # 頭出し欄は辞書順(ALPHABETICAL)のときしかダイアログに出さない設計
  # なので、ここではsession[:recommendation]を書き換えない。
  def pointAt
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)

    targetYomi = Yomi.toKatakana(params[:yomi_word])
    dbgLog("targetYomi", targetYomi)
    targetPage = pageForTargetChar(targetYomi)
    dbgLog("targetPage", targetPage)
    redirect_to works_path(:page => targetPage)
  end



  # GET    /works/:work_id/narrow(.:format)
  def narrow
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    if params[:aka_word].present?
      # 作品の通称での絞り込み
      target = "%" + params[:aka_word].downcase + "%"
      @works = Work.where('LOWER(aka) LIKE ?', target).order(aka: "ASC").paginate(page: params[:page], per_page: LINE_LIMIT10)
      # Castingで、Workを指しておらず、temp_work_nameがヒットするものをその昇順で
      @castingWithTempWorks = Casting.where(:work_id => nil).where('LOWER(temp_work_name) LIKE ?', target).order(temp_work_name: "ASC")

      @aka_word = params[:aka_word]
      dbgLog("@works", @works.inspect)
    elsif params[:series_word].present?
      if params[:series_word] == "*"
        # * のときは、シリーズ名があるものすべて
        @works = Work.where.not(:series_name => "").order(series_name: "ASC").order(series_serial: "ASC").order(sub_title: "ASC").paginate(page: params[:page], per_page: LINE_LIMIT10)
      else
        # 作品のシリーズ名での絞り込み
        target = "%" + params[:series_word].downcase + "%"
        @works = Work.where('LOWER(series_name) LIKE ?', target).order(series_serial: "ASC").order(sub_title: "ASC").paginate(page: params[:page], per_page: LINE_LIMIT10)
      end
      # Castingで、Workを指しておらず、temp_work_nameがヒットするものをその昇順で
      @castingWithTempWorks = Casting.where(:work_id => nil).order(temp_work_name: "ASC")

      @series_word = params[:series_word]
      dbgLog("@works", @works.inspect)
    elsif params[:genre_word].present?
      # 作品のジャンルやメモ内容での絞り込み
      target = "%" + params[:genre_word].downcase + "%"
      @works = Work.where('LOWER(tags) LIKE ?', target).order(aka: "ASC").paginate(page: params[:page], per_page: LINE_LIMIT10)
      # Castingで、Workを指しておらず、temp_work_nameのあるものをその昇順で
      @castingWithTempWorks = Casting.where(:work_id => nil).order(temp_work_name: "ASC")

      @genre_word = params[:genre_word]
    elsif params[:cast_word].present?
      keyword = params[:cast_word]
      if keyword.start_with?("[")
        # 役名で絞り込み
        # keywordの前後の[]を外しておく
        keyword = keyword.gsub(/\[|\]/, "") # 上書きするとparamも変わってしまう
        # character.idをキーとして、配役名を求めるハッシュを作る
        character2Name = Character.buildId2Name()

        # 全作品×全キャスティングをRubyでループするのではなく、まず名前が一致する
        # character.idを絞ってから、そのidを持つCastingのwork_idだけをDBに聞く
        matchingCharacterIds = character2Name.select { |id, name| name.present? && name.downcase.include?(keyword.downcase) }.keys
        workIds = Casting.where(:character_id => matchingCharacterIds).distinct.pluck(:work_id)
        @works = Work.where(id: workIds).order(aka: "ASC").paginate(page: params[:page], per_page: LINE_LIMIT10)
        @cast_word = params[:cast_word]
      else
        # 俳優名での絞り込み
        target = "%" + keyword .downcase + "%"
        # まずCastingに書かれた仮名称を比較して抜き出す      
        query = "SELECT
                works.id, works.aka, works.is_japanese, works.original_title, works.identifier, works.sub_title, works.release_date_id, works.tags, works.series_name, works.series_serial  
                FROM works INNER JOIN castings ON works.id = castings.work_id
                WHERE LOWER(castings.temp_actor_name) LIKE ?"
        arrayWorks = Work.find_by_sql([query, target])
        dbgLog("@works", @works.inspect)

        # 次にCastingのactor_idが示すActorを参照しているParticipantの通称と比較して抜き出す
        actor2Aka = Participant.buildActorId2Aka()
        # 全作品×全キャスティングをRubyでループするのではなく、まず名前が一致する
        # actor_idを絞ってから、そのidを持つCastingのwork_idだけをDBに聞く
        matchingActorIds = actor2Aka.select { |actorId, aka| aka.present? && aka.downcase.include?(keyword.downcase) }.keys
        workIds2 = Casting.where(:actor_id => matchingActorIds).distinct.pluck(:work_id)
        # 統合して並べ直す
        mergedWorkIds = arrayWorks.map(&:id) + workIds2
        @works = Work.where(id: mergedWorkIds).order(aka: "ASC").paginate(page: params[:page], per_page: LINE_LIMIT10)
        @cast_word = params[:cast_word]
      end

      # Castingで、Workを指しておらず、temp_work_nameのあるものをそのの昇順で。ただし
      # casting.temp_actor_nameがヒットするか、・・・しかし作品が未登録なら人は登録済みなので該当はないはず
      # @castingWithTempWorks = Casting.where(:work_id => nil).where('LOWER(temp_actor_name) LIKE ?', target).order(temp_work_name: "ASC")
      # Workを指しておらずtemp_work_nameのあるcastingsとparticpantsをactor_idでINNER JOINして、participants.akaがtargetにヒットするならそのcastings項目を取り出す
      query = "SELECT
                castings.id, castings.temp_work_name, castings.work_id, castings.character_id, castings.actor_id, castings.temp_actor_name
                FROM castings INNER JOIN participants ON castings.actor_id = participants.actor_id  
                WHERE castings.work_id IS NULL AND castings.temp_work_name IS NOT NULL  
                AND LOWER(participants.aka) LIKE ?
                "
      @castingWithTempWorks = Casting.find_by_sql([query, target])

    else
      @works = orderWorksByRecommend.paginate(page: params[:page], per_page: LINE_LIMIT10)
      # Castingで、Workを指しておらず、temp_work_nameのあるものをそのの昇順で
      @castingWithTempWorks = Casting.where(:work_id => nil).order(temp_work_name: "ASC")
    end

    dbgLog("@castingWithTempWorks", @castingWithTempWorks.inspect)

    # 高速化用ハッシュ群
    # 作品から媒体名(....で複数表示付き)を求めるハッシュ
    @work2MediumName = Rekord.buildWorkId2MediumName()
    # 作品から人物名、役名の並び、を求めるハッシュ
    @work2NameList = Work.buildWorkId2NameList()
    # actor.idをキーとしてparticipant.akaを牽けるハッシュを作っておく
    @actor2Participant = Participant.buildActorId2Participant


    render :action => "index", :layout => "layouts/listLayout"    
  end




  # GET /works/1
  # GET /works/1.json
  def show
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)

    @participantNames = Casting.getParticipantNameList(@work.id)  

    @relativelinks = Relativelink.where(:work_id => @work.id)

#    render :template => "shared/searchFrame"
  end

  # GET /works/new
  def new
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    @work = Work.new
    if params[:name].present?
      wName = params[:name].split(/<|>/)
      @work.aka = wName[0] 
    end
    # Participant#showから来ると、params:= {"name"=>"大統領の陰謀<なんたらかんたら>", "participant_id"=>"x"}
    if params[:participant_id].present?
      @handover = Hash.new
      @handover[:name] = wName[0] 
      participant = Participant.find(params[:participant_id].to_i)
      if wName[1].present?
        @handover[:participantName] = participant.aka + "[" + wName[1] + "]"
      else
        @handover[:participantName] = participant.aka
      end
    end 

    # 公開日を用意する。新規なのですべてnil
    @release_day = takeOutThatday(Useday::RELEASE_DAY, @work.release_date_id)

    dbgLog("@work", @work.inspect)

  end

  def handover
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # Participant#showからここに来る
    # params:= {"casting_id"=>"36", "name"=>"グラディエーター", "work_id"=>"0"}
    @work = Work.new
    # @handoverとして、作品名、Casting.id(これはhidden_fieldとしてcreateに渡るようにしておく)を渡す。
    @handover = Hash.new
    @handover[:name] = params[:name]
    @handover[:casting_id] = params[:casting_id]
    @handover[:participant_id] = params[:participant_id]
    # 作品名はプリセットしておく
    @work.aka = params[:name]
    # 公開日を用意する。新規なのですべてnil
    @release_day = takeOutThatday(Useday::RELEASE_DAY, @work.release_date_id)

    # newアクション画面をrenderする
    render :action => "new"
  end



  # GET /works/1/edit
  def edit
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # 公開日を組み立てる
    @release_day = takeOutThatday(Useday::RELEASE_DAY, @work.release_date_id)

    @participantNames = Casting.getParticipantNameList(@work.id)

  end

  # POST /works
  # POST /works.json
  def create
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"utf8"=>"✓", "authenticity_token"=>"3fkk/6Eq5b6xpznCZA5fEiBjuw1AIiQA1QE0uZZL0jC63oWYZ/YpsjC5iy86q2kpti8NP/FT8Ut2PDcHgLzpag==", 
    #           "work"=>
    #               {"aka"=>"キングスマン", "sub_title"=>"", "is_japanese"=>"0", "original_title"=>"", "identifier"=>"", "series_name"=>"", "series_serial"=>"", "tags"=>"", "genre"=>["Action", "Investigation"]
    #               }, 
    #
    #           "release_date_year"=>"", "release_date_month"=>"", "release_date_day"=>"", "release_day_id"=>"2378","commit"=>"登録・編集", "controller"=>"works", "action"=>"create"}
    # :casting_id もパラメータとして許可しておく
    params.require(:work).permit(:casting_id)

    # akaが空なら、入れ直しさせる
    if params[:work][:aka].blank?
      redirect_to new_work_path, alert: '通称が空です!' 
      return
    end
    
    releaseDayId = params[:release_day_id].to_i

    if params[:commit] == "登録・編集"
      # 2026-08-31: participants_controller.rbと同じ理由(「登録・編集」を
      # 直接押すと重複チェックを経ずに保存できてしまうバグ)で、ボタンに
      # よらず完全一致の重複だけは必ず確認する。同名の別作品であれば
      # 確認画面の「新たに作る」から続行できる。
      # confirm()は@workを上書きするが、この時点ではまだ@workに何も
      # 入れていないので退避は不要(participants_controller.rbとの違い)。
      confirm()
      if @matchedNames.size > 0
        render template: "works/confirm"
        return
      end

      # パラメータのtagsにジャンルを取り込む
      mergedTags = mergeGenre(params[:work][:tags], params[:work][:genre])
      params[:work][:tags] = mergedTags
      # パラメータでworkを作り
      @work = Work.new(work_params)
      # 公開日、引継ぎ
      @work.release_date_id = resetDate(Useday::RELEASE_DAY, "release_date", releaseDayId, params)
      # Thatday参照項目はすべて設定しておく
      # handoverによるcastingの更新は、work自身の保存後でないとidが決まらない
      respond_to do |format|
        if @work.save
          # handoverとしてcasting_idがあれば
          # その人はすでにActorもCastingも持っている。その作品が仮名になっているので
          if params[:work][:casting_id].present? # Participant#showからのcasting_idがあれば
            # Castingを特定して
            castingId = params[:work][:casting_id]
            dbgLog("castingId", castingId)
            casting = Casting.find(castingId.to_i)
            # Castingの仮作品名はnilとする
            casting.temp_work_name = nil
            # work_idに自身のidをセット
            casting.work_id = @work.id
            # Castingを保存する
            casting.save!
          end    
          # 抹消指示があったときは、その日付の値を空に
          if params[:work][:delete_required] == "1"
            releaseDate = Thatday.find(@work.release_date_id)
            releaseDate.initAndSave(Useday::RELEASE_DAY)
          end
          # 
          format.html { redirect_to @work, notice: '作品を追加しました' }
          format.json { render :show, status: :created, location: @work }
        else
          format.html { render :new }
          format.json { render json: @work.errors, status: :unprocessable_entity }
        end
      end
    else
      # 同名候補の確認
      confirm()
      render template: "works/confirm"
      return
    end
  end

  # PATCH/PUT /works/1
  # PATCH/PUT /works/1.json
  def update
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"utf8"=>"✓", "_method"=>"patch", "authenticity_token"=>"TvB....", 
    #           "work"=>{
    #                 "aka"=>"マッドマックス", "sub_title"=>"怒りのデスロード", "is_japanese"=>"0", "original_title"=>"", "identifier"=>"", 
    #                 "series_name"=>"マッドマックス", "series_serial"=>"04", "delete_required"=>"1", "tags"=>"27年ぶりの四作目", "genre"=>["Action", "Sci-Fi"]}, 
    #           "release_date_year"=>"2015", "release_date_month"=>"", "release_date_day"=>"", "commit"=>"登録・編集", 
    #           "controller"=>"works", "action"=>"update", "id"=>"202"}
    if params[:commit] == "登録・編集"    
      @work.release_date_id = resetDate(Useday::RELEASE_DAY, "release_date", @work.release_date_id, params)
      # 公開日の入力あればセット
      # # 初期設定漏れを救済・・・ずっと日付が入らないことがあるので残すしかない
      # if @work.release_date_id.blank?
      #   theDay = Thatday.new
      #   theDay.initAndSave(Useday::RELEASE_DAY)
      #   @work.release_date_id = theDay.id
      #   @work.save!
      # end
      # resetDate(Useday::RELEASE_DAY, "release_date", @work.release_date_id, params)

      # tagsにジャンルを取り込む
      mergedTags = mergeGenre(params[:work][:tags], params[:work][:genre])
      params[:work][:tags] = mergedTags

      respond_to do |format|
        if @work.update(work_params)
          # 抹消指示があったときは、その日付の値を空に
          if params[:work][:delete_required] == "1"
            releaseDate = Thatday.find(@work.release_date_id)
            releaseDate.initAndSave(Useday::RELEASE_DAY)
          end
          # 
          format.html { redirect_to @work, notice: '作品情報を変更しました' }
          format.json { render :show, status: :ok, location: @work }
        else
          format.html { render :edit }
          format.json { render json: @work.errors, status: :unprocessable_entity }
        end
      end
    else
      # 同名候補の確認
      confirm()
      render template: "works/confirm"
      return
    end
  end

  # DELETE /works/1
  # DELETE /works/1.json
  def destroy
    # 念のため再チェック
    if @work.isDeletable?
      # 参照しているThatday公開日(その基準日も)は削除
      if @work.release_date_id.present? && @work.release_date_id != 0
        releaseday = Thatday.find(@work.release_date_id)
        releaseday.voidBasedday()
        releaseday.destroy
      end
      # 参照されている参照されている、全Rekord, Appreciationについては、
      # まずそれらが参照しているThatday(録画日、鑑賞日などその基準日)も一括削除してから
      Rekord.where(:work_id => @work.id).each do |rekord|
        if rekord.rekorded_day_id.present? && rekord.rekorded_day_id != 0 
          rekordedday = Thatday.find(rekord.rekorded_day_id)
          rekordedday.voidBasedday()
          rekordedday.destroy
        end
      end
      # 全Rekordを削除
      Rekord.where(:work_id => @work.id).destroy_all
      #
      Appreciation.where(:work_id => @work.id).each do |appreciation|
        if appreciation.saw_day_id.present? && appreciation.saw_day_id != 0
          sawday = Thatday.find(appreciation.saw_day_id)
          sawday.voidBasedday()
          sawday.destroy
        end
      end
      # 全Appreciationを削除
      Appreciation.where(:work_id => @work.id).destroy_all
      # 参照されている全RelativeLinkを削除
      Relativelink.where(:work_id => @work.id).destroy_all
      # そしてWorkを削除
      @work.destroy
      respond_to do |format|
        format.html { redirect_to works_url, notice: @work.concateName() + 'についての情報を一括、削除しました' }
        format.json { head :no_content }
      end
    else
      redirect_to works_url, alert: @work.concateName() + 'は、まだ参照されています!'
    end
  end

  # GET    /works/grant(.:format) 
  def grant()
    # workにrekord, appreciationを接続し、配下のactor分に展開したものを出力する
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)

    # work.idをキーとして最新の媒体名を牽けるハッシュを作っておく
    @work2MediumName = Rekord.buildWorkId2MediumName()
    # actor.idをキーとしてparticipant.akaを牽けるハッシュを作っておく
    @actor2Aka = Participant.buildActorId2Aka()
    # character.idをキーとして、配役名を求めるハッシュも作る
    @character2Name = Character.buildId2Name()    

    # JOINするのはworksとcastings必要なものは
    #   works.id, aka, sub_title, isJapanese, original_title, identifier, series_name, seieas_serial, tags, 
    #   temp_work_name, credit_order, actor_id, temp_actor_name, character_id

    query = "SELECT
              works.id, aka, sub_title, is_japanese, original_title, identifier, series_name, series_serial, tags, 
              temp_work_name, credit_order, actor_id, temp_actor_name, character_id 
              FROM works 
              LEFT JOIN castings ON works.id = castings.work_id 
              ORDER BY works.id, credit_order, castings.created_at
            " 
    @works = Work.find_by_sql(query)

    respond_to do |format|
      format.html {render :layout => "layouts/listLayout"}
      format.csv do
        filename = ERB::Util.url_encode('作品出演者ダウンロード.csv')
        send_data render_to_string, filename: filename, type: :csv
      end
    end    

  end


  private

    # safeReturnToはApplicationControllerに移動(vaults#toggleとの共有のため)

    def confirm
      # 完全一致の作品名と、類似作品名を集める
      dbgTitle(controller_name, action_name, "confirm=>enter")    
      dbgLog("params", params)
      if params[:id].present?
        @work = Work.find(params[:id].to_i)
      else
        @work = nil
      end
      @paramName = params[:work][:aka]
      # 元画面にもどるために、@castingと@particpantを取り出す
      castingId = params[:work][:casting_id]
      if castingId.present?
        @casting = Casting.find(castingId.to_i)
        if @casting.actor_id.present?
          actor = Actor.find(@casting.actor_id)
          @participant = Participant.where(:actor_id => actor.id).first
        end
      else
        @casting = nil
      end
      # 完全にマッチする作品候補名とそのid
      @matchedNames = Hash.new
      Work.order(aka: "ASC").each do |work|
        # 日本語では半角全角スペース抜きで比較する
        akaNrml = work.aka.gsub(/[ 　]/, "")
        nameNrml = @paramName.gsub(/[ 　]/, "")
        if nameNrml == akaNrml
          @matchedNames[work.aka] = work.id
        end
      end
      # 類似作品候補名とそのid
      @likedNames = Hash.new
      Work.order(aka: "ASC").each do |work|
        ####英語なら半角小文字にして、スペース前後で分けたい。以下は日本語モード
        # =~ /^[0-9A-Za-z]+$/ こんな感じで判定かな
        ####カタカナは全角必須。半角->全角変換はしない
        # 準備。
        akaNrml = work.aka.gsub(/[ 　]/, "") # テーブル側は空白を除去し、
        # nameNrml = @paramName.gsub(/[ 　]/, "")
        nameNrml = @paramName # 入力名はそのまま
        # セパレータ(スペースや・、#/)でちぎって
        firstName = nameNrml.split(/[ 　・#：♯／\/]/)[0]
        subName = nameNrml.split(/[ 　]/)[1]
        prefix = nameNrml[0..3]

        if akaNrml.start_with?(@paramName)
          # @paramNameを前方一致のキーワードとみなして、akaと曖昧一致するか
          @likedNames[work.aka] = work.id
        elsif firstName.present? && akaNrml.include?(firstName)
          # @paramNameをセパレータで分割した最初の部分が、akaと曖昧一致するか
          @likedNames[work.aka] = work.id
        elsif subName.present? && akaNrml.include?(subName)
          # @paramNameをセパレータで分割した二番目の部分が、akaと曖昧一致するか
          @likedNames[work.aka] = work.id
        elsif prefix.present? && akaNrml.start_with?(prefix)
          # @paramNameの先頭4文字が、akaと前方一致するか
          @likedNames[work.aka] = work.id
        end
      end
    end

    def select_work
      dbgTitle(controller_name, action_name, "enter")    
      if params[:work_id].present?
        workId = params[:work_id].to_i
        @work = Work.find(workId)
      else
        # workId = Work.last.id
        # 並び順に従うべきなので
        @work = selectWorkByRecommend(nil, nil)
      end
    end

    def mergeGenre(tags, genres)
      # ["Action", "Sci-Fi"]
      if genres.blank?
        return tags
      else
        result = ""
        genres.each do |genre|
          result += "#" + genre
        end
        if tags.start_with?("#")
          return result + tags
        else
          return result + " " + tags
        end
        # tags = "#Action#Sci-Fi" + oldTags
      end
    end

    # 旧binarySearchByTargetAsc(2026-08-28廃止)。ページをまたいでRubyのコード
    # ポイント比較でDB照合順序を推測する二分探索だったが、(a)漢字範囲でRubyの
    # 比較とPostgresのja_JP照合順序がズレて誤ったページに着地する、(b)純カタ
    # カナ範囲(例:「タ」)でも境界判定に off-by-one があり1ページ手前に着地
    # する、の2種の不具合を抱えていた。DBに直接ランクを聞くこの方式なら
    # どちらの不具合も原理的に起きない。
    def pageForTargetChar(targetChar)
      dbgTitle(controller_name, action_name, "pageForTargetChar enter")
      dbgLog("targetChar", targetChar)
      # 2026-08-29: aka→yomi基準に変更。一覧表の並び自体がyomi基準になった
      # ため、頭出し先のランクもyomiで数えないと整合しない。
      # 同日追記:降順(Direction::DESC)のときは一覧表自体が逆順に並ぶため、
      # ランクも「targetより大きいものの件数」で数え直さないと全く違うページに
      # 飛んでしまう(降順スイッチを入れたまま試して発覚)。
      # 2026-09-12: yomi列をCOLLATE "ja-x-icu"化したことで「ヴ」等を含む
      # 自由入力でも列の照合順序だけで正しく比較できるようになったため、
      # 従来のtranslate(ヴ→ウ)による左右辺の変換は不要になり撤去。
      if session[:sortDirection] == Direction::DESC
        rank = Work.where("yomi > ?", targetChar).count
      else
        rank = Work.where("yomi < ?", targetChar).count
      end
      dbgLog("rank", rank)
      return (rank / LINE_LIMIT10.to_f).floor + 1
    end

  
  # Use callbacks to share common setup or constraints between actions.
    def set_work
      @work = Work.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def work_params
      params.require(:work).permit(:aka, :yomi, :is_japanese, :original_title, :identifier, :sub_title, :release_date_id, :tags, :series_name, :series_serial)
    end
end
