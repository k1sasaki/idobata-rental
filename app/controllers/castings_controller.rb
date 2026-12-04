class CastingsController < ApplicationController
  before_action :set_casting, only: [:show, :update, :destroy] # edit
  before_action :check_areYouOwner, only: [:add, :register, :new, :edit, :create, :update, :destroy]


  # GET    /castings/:casting_id/import(.:format) 
  def import
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {:casting_id => 0, :work_id => xxxx作業中の作品id}    
    workId = params[:work_id].to_i
    @work = Work.find(workId)
    # 作品フルネーム(作業中の作品を除く)リストを作り
    @selectionList = Work.otherWorkList(workId)

    dbgLog("@selectionList", @selectionList.inspect())

    # 検索情報も持ち回る
    # import画面表示
  end

  # POST   /castings/:casting_id/select_work(.:format)
  def select_work
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {
    #   "utf8"=>"✓", 
    #   "authenticity_token"=>"MYzYRUMy8rxUvH6qJ4bYpRymxlisUg9mN26UtDr1fIh8nT54Wt4ZX3S13AFzYaRBL33vfvUf+wUjQ2p4Vgq+BA==", 
    #   "temp_work_name"=>"xxxx", # 頭出し文字列 
    #   "commit"=>"^", # 頭出し指示
    #   "selected_work_id"=>"2883", # 選ばれていた作品id ここでは無視 
    #   "work_id"=>"2616",  # 作業中の作品id 
    #   "controller"=>"castings", 
    #   "action"=>"select_work",
    #   "casting_id"=>"0"
    # }
    workId = params[:work_id].to_i
    @work = Work.find(workId)
    # 頭出し指示なら
    if params[:commit] == "^" || params[:commit] == "%" # ^:頭出し、%:どこでも
      @pointAt = params[:temp_work_name]      
      # 作品フルネーム(作業中の作品を除く)リストを作り
      @selectionList = Work.otherWorkList(workId)
      # 検索情報も持ち回る
      if params[:commit] == "^" # 頭出し
        # 頭出し指示あるので、selected条件を作る。
        target = @pointAt.downcase + "%"
      else
        # 任意の場所でのselected条件を作る。
        target = "%" +  @pointAt.downcase + "%" # 先頭でなくても含まれればよい
      end
      nearlyWork = Work.where('LOWER(aka) LIKE ?', target).order(aka: "ASC").first
      if nearlyWork.present?
        @pointedWorkId = nearlyWork.id # 頭出し対象作品id
      else
        @pointedWorkId = nil
      end
      # import画面再表示
      render :action => "import"
      return      
    end
    # 作品特定なら、その作品の出演者をすべて表示する
    # 名前指定なら
    if params[:temp_work_name].present?
      @selectedWork = Work.where(:aka => params[:temp_work_name]).first
      if @selectedWork.blank?
        # 特定できないときは、
        # 作品フルネーム(作業中の作品を除く)リストを作り
        @selectionList = Work.otherWorkList(workId)
        # 検索情報も持ち回る
        # メッセージ付きで
        # import画面再表示
        flash.now[:alert] = '作品が見つかりません'
        render :action => "import"
        return      
      end
    else
      @selectedWork = Work.find(params[:selected_work_id])
      @pointedWorkId = @selectedWork.id # 取込み元作品idを維持
    end
    # 
    # 指定された作品のParticipantリスト(全リストではなく、作業中の作品に登録済みの俳優は除く)
    @castingList = @selectedWork.getCastingList(@work.id)
    dbgLog("@castingList", @castingList.inspect)
    # 登録済みの人も下段に見せるが、viewでCastingから、仮も含めてcredit_order順に見せる
    # このとき登録済み分についてactor_idから人物名を牽くために
    @actor2Aka = Participant.buildActorId2Aka()
    # 検索情報も付与
    # 作品フルネーム(作業中の作品を除く)リストを作り
    @selectionList = Work.otherWorkList(workId)
    ## 出演者にはチェックボックスを付ける
    ## 作業中の作品にすでに居るactorは表示はさせるが、チェックボックスはつけない・・・または見せない

    # select_work画面表示・・・実は
    # import画面再表示
    render :action => "import"

  end

  # POST   /castings/:casting_id/copy(.:format) 
  def copy
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {
    #   "utf8"=>"✓", 
    #   "authenticity_token"=>"CyxTUSZ/ktZsUmZNpkfRxFmpvtBzpe9tgIqgl5r2gnH7QKL50ngabKooZP08xliv9c+eBjw8IEpqExxMyCuEwQ==", 
    #   "castingIds"=>{
    #     "1938"=>"true", 
    #     "1940"=>"true", 
    #     "1941"=>"true", 
    #     "1942"=>"true", 
    #     "1945"=>"true", 
    #     "1946"=>"true"
    #   }, 
    #   "commit"=>"取込む", 
    #   "work_id"=>"654", 
    #   "controller"=>"castings", 
    #   "action"=>"copy", 
    #   "casting_id"=>"0"
    # }
    workId = params[:work_id].to_i
    @work = Work.find(workId) # 処理中の作品
    # キャスティングidのハッシュを取り出し
    castingIds = params[:castingIds]
    dbgLog("castingIds", castingIds)
    if castingIds.blank?
      # 対象がないときは、
      # 作品フルネーム(作業中の作品を除く)リストを作り
      @selectionList = Work.otherWorkList(workId)
      # 検索情報も持ち回る
      # メッセージ付きで
      # import画面再表示
      flash.now[:alert] = '取込み元の作品から、選び直してください。'
      render :action => "import"
      return      
    end
    # id値でキャスティングを順に取り出し
    castingIds.keys.each do |castingIdStr|
      sourceCasting = Casting.find(castingIdStr.to_i)
      dbgLog("sourceCasting", sourceCasting.inspect)
      # 新たなキャスティングを作り
      destinationCasting = Casting.new
      # 取り出した内容をコピーし()
      # x:credit_order
      # temp_work_name
      # x:work_id
      # character_id
      # actor_id
      # temp_actor_name
      # x:work_order
      destinationCasting.attributes = sourceCasting.attributes
      destinationCasting.id = nil # idはリセットしておく
      destinationCasting.credit_order = nil
      destinationCasting.work_order = nil
      # 処理中の作品に紐づけて
      destinationCasting.work_id = workId
      # 保存する
      destinationCasting.save!
    end
    # その作品の照会画面へ
    redirect_to work_path(:id => workId), notice: '出演者を取込みました'   
  end


  # GET    /castings/:casting_id/add(.:format) 
  def add
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    workId = params[:work_id].to_i
    @work = Work.find(workId)
    # Participantリスト(全リストではなく、登録済み俳優を除く)
    @participantList = Participant.unAppeared(@work.id)
    dbgLog("@participantList", @participantList.inspect)
    # 登録済みの人も下段に見せるが、viewでCastingから、仮も含めてcredit_order順に見せる
    # このとき登録済み分についてactor_idから人物名を牽くために
    @actor2Aka = Participant.buildActorId2Aka()
    # 検索情報も付与
    # add画面を表示する
  end

  # POST   /castings/:casting_id/register(.:format) 
  def register
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"utf8"=>"✓", 
    #   "authenticity_token"=>"nzNwU1eBzc0U+QNsyDy4w7ocaoYZJSfmx9ktGM2OOMN41WeNm5BX6NWuCF1LNB4n4lli1A/Hb7eIhBurdYsgFg==", 
    #   "credit_order"=>"", 
    #   "temp_actor_name"=>"", 
    #   "commit"=>"^", または "追加" 
    #   "character_name"=>"", 
    #   "participant"=>{
    #     "participant_id"=>"128"
    #   }, 
    #   "work_id"=>"3488", 
    #   "controller"=>"castings", 
    #   "action"=>"register", 
    #   "casting_id"=>"0"
    # }
    if params[:commit] == "^"
      # 頭出し指示なら、仮名を頭出し文字として取り出して、再表示
      @pointAt = params[:temp_actor_name]
      workId = params[:work_id].to_i
      @work = Work.find(workId)
      # Participantリスト(全リストではなく、登録済み俳優を除く)
      @participantList = Participant.unAppeared(@work.id)
      dbgLog("@participantList", @participantList.inspect)
      # 登録済みの人も下段に見せるが、viewでCastingから、仮も含めてcredit_order順に見せる
      # このとき登録済み分についてactor_idから人物名を牽くために
      @actor2Aka = Participant.buildActorId2Aka()
      # 検索情報も付与
      # 頭出し指示あるので、selected条件を作る。ヒットしないときは頭出しさせない
      target = @pointAt.downcase + "%"
      nearlyPerson = Participant.where('LOWER(aka) LIKE ?', target).order(aka: "ASC").first
      if nearlyPerson.present?
        @pointedParticipantId = nearlyPerson.id # 頭出し対象人物id
      else
        @pointedParticipantId = nil
      end
      # add画面を表示する
      render :action => "add"
      return      
    end

    if params[:participant].present? 
      participantId = params[:participant][:participant_id].to_i
    end
    tempActorName = params[:temp_actor_name]
    characterName = params[:character_name]
    credit_order = params[:credit_order]
    workId = params[:work_id].to_i
    dbgLog("participantId", participantId)
    dbgLog("tempActorName", tempActorName)
    dbgLog("chracterName", characterName)
    dbgLog("workId", workId)
    # Character・Castingの作成とWorkのtouchを一体の操作として
    ActiveRecord::Base.transaction do
      # Character作り、配役名を設定
      character = Character.new
      character.temp_part_name = characterName
      # Castingを作り
      casting = Casting.new
      # 順序はそのままセット
      casting.credit_order = credit_order
      if tempActorName.present?
        # 出演者仮名があればそれを仮名にセットしてactor_idはnil
        # ここでは入力のparticipantIdは無視
        casting.temp_actor_name = tempActorName
        casting.actor_id = nil
      else
        # 仮名がなければ仮名はnilとしてparticipant_idからactor_idを求めてセットする
        # ただし
        # participantがあっても、作品とは紐づいていないこともあるので
        @participant = Participant.find(participantId)
        # Actorを持っているか確認し、なければ作って紐づける
        @actor = @participant.ensureActor!()
        # その上で
        casting.temp_actor_name = nil
        casting.actor_id = @actor.id
        dbgLog("casting.actor_id", casting.actor_id)
      end
      # character_idが要るので、ここで一度だけ保存
      character.save!
      casting.work_id = workId
      casting.character_id = character.id
      casting.save!
    end
    # Workを表示
    redirect_to work_path(:id => workId), notice: '出演者を追加しました'   

  end


  # GET /castings/1
  # GET /castings/1.json
  def show
  end

  # GET /castings/new
  def new
    @casting = Casting.new
  end

  # POST /castings
  # POST /castings.json
  # def create
  #   @casting = Casting.new(casting_params)

  #   respond_to do |format|
  #     if @casting.save
  #       format.html { redirect_to @casting, notice: 'Casting was successfully created.' }
  #       format.json { render :show, status: :created, location: @casting }
  #     else
  #       format.html { render :new }
  #       format.json { render json: @casting.errors, status: :unprocessable_entity }
  #     end
  #   end
  # end

  # GET /castings/1/edit
  def edit
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    workId = params[:work_id].to_i
    @work = Work.find(workId)
    @castings = Casting.each_by_credit_order(@work.id)
    # Participantリストを作り
    @participants = Participant.orderByYomiForPulldown
    # 検索情報も付与
    # 編集画面を表示する
  end


  # PATCH/PUT /castings/1
  # PATCH/PUT /castings/1.json
  def update
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"participant"=>{"participant_id"=>""}, "temp_actor_name"=>"ポール・ニューマン", "character_name"=>"ヘンリー", "id"=>"14"}
    # params:= {
    #   "utf8"=>"✓", 
    #   "_method"=>"put", 
    #   "authenticity_token"=>"7ZhPkXnRq5IPjERln3eafltjKd3OM4P2G2OIrJe2Rzcd9L45jdYjKMn2RtUF9hMV9wUJC4GqTNHx+jR3xWtBhw==", 
    #   "temp_actor_name"=>"藤木悠", 
    #   "work_id"=>"1022", 
    #   "commit"=>"^", 
    #   "character_name"=>"", 
    #   "participant"=>{
    #     "participant_id"=>""
    #   }, 
    #   "controller"=>"castings", 
    #   "action"=>"update", 
    #   "id"=>"1673"
    # }

    participantId = params[:participant][:participant_id].to_i
    tempActorName = params[:temp_actor_name]
    characterName = params[:character_name]
    @tagetCastingId = @casting.id # 現在編集中の配役id
    # credit_order は現状を維持
    dbgLog("participantId", participantId)
    dbgLog("tempActorName", tempActorName)
    # 
    if params[:commit] == "^"
      # 頭出し指示なら、仮名を頭出し文字として取り出して、変更画面を再表示
      workId = params[:work_id].to_i
      @work = Work.find(workId)
      # 頭出し指示あるので、selected条件を作る。ヒットしないときは頭出しさせない
      target = tempActorName.downcase + "%"
      nearlyPerson = Participant.where('LOWER(aka) LIKE ?', target).order(aka: "ASC").first
      if nearlyPerson.present?
        @pointedParticipantId = nearlyPerson.id # 頭出し対象人物id
      else
        @pointedParticipantId = nil
      end
      @castings = Casting.each_by_credit_order(@work.id)
      # Participantリストを作り
      @participants = Participant.orderByYomiForPulldown
      # 検索情報も付与
      # edit画面を表示する
      render :action => "edit"
      return      
    end

    # Castingを特定し
    # @casting = Casting.find(params[:id])
    # CastingからCharactorとWorkも特定する
    @character = Character.find(@casting.character_id)
    # 
    # 入力があった項目を置き換える。
    actorNameChange = nil
    if participantId.present? && participantId != 0 
      # participant_idが入力されていれば、該当する指定されたActorと紐づけ1、仮名は無効とする
      @participant = Participant.find(participantId)
      # Actorを持っているか確認し、なければ作って紐づける
      @actor = @participant.ensureActor!()
      # その上で
      @casting.temp_actor_name = nil
      @casting.actor_id = @actor.id
      actorNameChange = true
      dbgLog("@casting.actor_id", @casting.actor_id)
    elsif tempActorName.present?
      # participant_idの入力がなくて、temp_actor_nameが入力されていれば、actor_idとの紐付けは断ち、仮名を有効とする
      @casting.temp_actor_name = tempActorName
      @casting.actor_id = nil
      actorNameChange = true
      dbgLog("@casting.temp_actor_name", @casting.temp_actor_name)
    end
    # if actorNameChange == true   
    #   # 変更があれば、Castingをsaveする
    #   @casting.save!
    # end
    # キャスティングは常に更新
    @casting.save!

    # 役名が変更されていれば、上書きする
    characterNameChange = nil
    if @character.temp_part_name != characterName
      @character.temp_part_name = characterName
      @character.save!      
      characterNameChange = true
    end
    if actorNameChange == true
      if characterNameChange == true
        message = "出演者と役名を書き変えました"
      else
        message = "出演者を書き変えました"
      end
    else
      if characterNameChange == true
        message = "役名を書き変えました"
      else
        message = "出演者に変更はありません"
      end
    end
    dbgLog("message", message)
    # Work#showへ
    if actorNameChange == true || characterNameChange == true
      redirect_to work_path(:id => @casting.work_id), notice: message
    else
      #  変更がなければ、その旨警告
      redirect_to work_path(:id => @casting.work_id), alert: message
    end
    return

  end

  # PUT    /castings/bulk(.:format) 
  def bulk
    # 一括変更は順序だけ
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"credit_order1"=>"3", "credit_order2"=>"4", "credit_order3"=>"5", "credit_order4"=>"1", "credit_order5"=>"2", 
    #   "utf8"=>"✓", "_method"=>"put", "authenticity_token"=>"fclU3tqnBEy3y4....", "commit"=>"一括変更", 
    #   "work_id"=>"212", "controller"=>"castings", "action"=>"bulk"}    
    workId = params[:work_id].to_i
    # 編集画面と同じ並びでcastingsを取り出し
    i = 0
    Casting.each_by_credit_order(workId) do |casting|
      # その順番で入力パラメータのcredit_orderNを特定し、その値を新しいcredit_order値として
      i += 1
      # オーダが空のものは変更しない(空のまま表示は末尾に回る)
      if params["credit_order" + i.to_s].present?
        newOrder = params["credit_order" + i.to_s].to_i
        dbgLog("newOrder", newOrder)
        casting.credit_order = newOrder
        # Castingをsave!
        casting.save!
      end
    end    
    redirect_to work_path(:id => workId), notice: '出演者順序を一括更新しました'
  end

  # DELETE /castings/1
  # DELETE /castings/1.json
  def destroy
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"id"=>"14"}
    # Castingを特定し
    # @casting = Casting.find(params[:id])
    # Characterがほかに参照されていないならそれを削除し
    @character = Character.find(@casting.character_id)
    if @character.isOtherRefered(@casting.id) 
      dbgLog("このキャラクタは残す", @character.temp_part_name)
    else
      dbgLog("このキャラクタは削除する", @character.temp_part_name)
      @character.destroy!
    end
    # Castingを削除する
    @casting.destroy!
    if @casting.work_id.present?
      # 作品上での出演取消し
      # Work#showへ
      redirect_to work_path(:id => @casting.work_id), notice: '作品への出演を取消しました'
      return
    else
      # 未登録の作品の削除(作品に紐づかないキャスティングの削除)
      redirect_to works_path(), notice: '作品の仮登録を取消しました'
      return
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_casting
      @casting = Casting.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def casting_params
      params.require(:casting).permit(:credit_order, :temp_work_name, :work_id, :character_id, :actor_id, :temp_actor_name, :work_order)
    end

end
