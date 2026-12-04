class ActorsController < ApplicationController
  before_action :set_actor, only: [:show, :edit, :update, :destroy]
  before_action :check_areYouOwner, only: [:new, :add, :register, :create, :edit, :update, :destroy]

  # GET    /actors/:actor_id/add(.:format)     
  def add
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    actorId = params[:actor_id].to_i
    participantId = params[:participant_id].to_i
    @participant = Participant.find(participantId)
    # Actorを持っているか確認し、なければ作って紐づける
    @actor = @participant.ensureActor!()
    # 作品フルネーム(既出作を除く)リストを作り
    @selectionList = Work.unAppearedArrayList(@actor.id)
    # 出演済みの作品フルネームリストも下段に見せるために
    @registeredList = Work.appearedArrayList(@actor.id)

    # 検索情報も付与

    # add画面を表示する
    # render :layout => "layouts/listLayout"    
  end
  
  # POST   /actors/:actor_id/register(.:format)  
  def register
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"work"=>{"work_id"=>"5"}, "temp_work_name"=>"グッドモーニング・ショー", "character_name"=>"キャスターA", "participant_id"=>"3", "actor_id"=>"2"}
    @actor = Actor.find(params[:actor_id].to_i)
    @participant = Participant.find(params[:participant_id].to_i)
    tempWorkName = params[:temp_work_name]
    characterName = params[:character_name]
    work_order = params[:work_order]
    dbgLog("tempWorkName", tempWorkName)
    dbgLog("characterName", characterName)
    #    
    if params[:commit] == "^"
      # 頭出し指示なら、仮名を頭出し文字として取り出して、再表示
      @pointAt = params[:temp_work_name]
      #
      actorId = params[:actor_id].to_i
      participantId = params[:participant_id].to_i
      @participant = Participant.find(participantId)
      # Actorを持っているか確認し、なければ作って紐づける
      @actor = @participant.ensureActor!()
      # 作品フルネーム(既出作を除く)リストを作り
      @selectionList = Work.unAppearedArrayList(@actor.id)
      # 出演済みの作品フルネームリストも下段に見せるために
      @registeredList = Work.appearedArrayList(@actor.id)
      # 検索情報も付与
      # 頭出し指示あるので、selected条件を作る。ヒットしないときは頭出しさせない
      target = @pointAt.downcase + "%"
      nearlyWork = Work.where('LOWER(aka) LIKE ?', target).order(aka: "ASC").first
      if nearlyWork.present?
        @pointedWorkId = nearlyWork.id # 頭出し対象作品id
      else
        @pointedWorkId = nil
      end
      # add画面を表示する
      render :action => "add"
      return      
    end
    
    if tempWorkName.blank? && params[:work_id].blank?
      # どちらもなければ、やりなおし
      # Participantを表示
      redirect_to participant_path(:id => @participant.id), alert: '出演作品を指定してください!!'
      return
    end

    # Character・Castingの作成とParticipantのtouchを一体の操作として
    ActiveRecord::Base.transaction do
      # Character作り、キャラクタの仮名を設定してsave
      character = Character.new
      character.temp_part_name = characterName
      character.save!

      # Castingを作り
      casting = Casting.new
      if tempWorkName.present?
        # 作品仮名があれば、それをセットしてwork_idはnil
        casting.temp_work_name = tempWorkName
        casting.work_id = nil
      else
        # 作品仮名がなければ、仮名はnilとしてwork_idに現作品のidをセット
        workId = params[:work_id].to_i
        dbgLog("workId", workId)
        casting.temp_work_name = nil
        casting.work_id = workId
      end
      #  character_id、actor_idをセットして
      casting.character_id = character.id
      casting.actor_id = @actor.id
      #  出演作順序をセット
      casting.work_order = work_order
      #  save
      casting.save!
    end
    # Participantを表示
    redirect_to participant_path(:id => @participant.id), notice: '出演作品を追加しました'   
  end

  # GET /actors
  # GET /actors.json
  def index
  # 　castingsとparticipantsをactor.idでLEFT JOIN してparticipants.id, akaを得る
  # 　castingsとworksをwork.idでLEFT JOINしてworks.aka, sub_titleを得る
  # 　castingsとcharactersをcharacter.idでLEFT JOINしてcharacters.temp_part_nameを得る
  # 　これを@extentedCastings
    query = "SELECT 
              castings.id, castings.temp_work_name, castings.temp_actor_name, castings.credit_order, participants.id AS participant_id, participants.aka AS actor_name, works.aka, works.sub_title, characters.temp_part_name 
              FROM castings
              LEFT JOIN participants ON castings.actor_id = participants.actor_id  
              LEFT JOIN works ON castings.work_id = works.id  
              LEFT JOIN characters ON castings.character_id = characters.id 
              ORDER BY actor_name, temp_actor_name, credit_order
            " 
    page = (params[:page].presence || 1).to_i
    totalCount = ActiveRecord::Base.connection.select_value("SELECT count(*) FROM (#{query}) AS sub").to_i
    offset = (page - 1) * LINE_LIMIT10
    rows = Casting.find_by_sql(query + " LIMIT #{LINE_LIMIT10} OFFSET #{offset}")
    @extentedCastings = WillPaginate::Collection.create(page, LINE_LIMIT10, totalCount) { |pager| pager.replace(rows) }
    render :layout => "layouts/listLayout"    
  end

  # GET /actors/1
  # GET /actors/1.json
  def show
  end

  # GET /actors/new
  def new
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    @actor = Actor.new
  end

  # GET /actors/1/edit
  def edit
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # @actor = Actor.find(params[:actor_id].to_i)
    @participant = Participant.find(params[:participant_id].to_i)
    if @participant.actor_id.present? && @participant.actor_id != 0
      @castings = Casting.each_by_work_order(@actor.id)
      # 作品フルネーム(こちらは全件)リストを作り
      @selectionList = Work.buildSelectionListByName()
      # 検索情報も付与

      # render :layout => "layouts/listLayout"          
    else
      # actorがないので、警告してParticipant#showへ
      redirect_to participant_path(:id => @participant.id), alert: '俳優の設定がありません!!'   
      return
    end
  end

  # POST /actors
  # POST /actors.json
  # def create
  #   dbgTitle(controller_name, action_name, "enter")    
  #   dbgLog("params", params)
  #   @actor = Actor.new(actor_params)

  #   respond_to do |format|
  #     if @actor.save
  #       format.html { redirect_to @actor, notice: 'Actor was successfully created.' }
  #       format.json { render :show, status: :created, location: @actor }
  #     else
  #       format.html { render :new }
  #       format.json { render json: @actor.errors, status: :unprocessable_entity }
  #     end
  #   end
  # end

  # PATCH/PUT /actors/1
  # PATCH/PUT /actors/1.json
  def update
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"work"=>{"work_id"=>""}, "temp_work_name"=>"グッドモーニング・ショー", "character_name"=>"キャスターB", 
    #   "participant_id"=>"3", "casting_id"=>"2", "id"=>"2"}
    # @actor = Actor.find(params[:actor_id].to_i)
    @participant = Participant.find(params[:participant_id])
    # Castingを特定し
    @casting = Casting.find(params[:casting_id])
    # CastingからCharactorも特定する
    @character = Character.find(@casting.character_id)
    # 入力があった項目を置き換える。
    workId = params[:work_id]
    tempWorkName = params[:temp_work_name]
    characterName = params[:character_name]

    workNameChange = false
    characterNameChange = false

    if workId.present?
    # work_idが入力されていれば、指定された作品と紐づける
      @casting.work_id = workId
      @casting.temp_work_name = nil
      workNameChange = true
    elsif tempWorkName.present?
    # work_idの入力がなくて、temp_work_nameが入力されていれば、work_idとの紐付けは断ち、仮名を有効とする
      @casting.work_id = nil
      @casting.temp_work_name = tempWorkName
      workNameChange = true
    end
    if workNameChange == true
      # 変更があれば、Castingをsaveする
      @casting.save!
    end

    # character_nameは上書きするが、変更は確認する
    if characterName.present?
      if @character.temp_part_name != characterName
        characterNameChange = true
      end
    else
      if characterName.present?
        characterNameChange = true
      end
    end
    @character.temp_part_name = characterName
    @character.save!      

    if workNameChange == true 
      if characterNameChange == true
        message = "出演作品と役名を書き変えました"
      else
        message = "出演作品を書き変えました"
      end
    else
      if characterNameChange == true
        message = "役名を書き変えました"
      else
        message = "出演作品に変更はありません"
      end
    end
    # Participant#showへ
    if workNameChange == true || characterNameChange == true
      redirect_to participant_path(:id => @participant.id), notice: message   
    else
      #  変更がなければ、その旨警告
      redirect_to participant_path(:id => @participant.id), alert: message
    end
    return
  end

  # PUT    /actors/bulk(.:format)
  def bulk
    # 一括変更は順序だけ
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {
    #   "work_order1"=>"", "work_order2"=>"", "work_order3"=>"",,,, "work_orderN"=>"", 
    #   "utf8"=>"✓", 
    #   "_method"=>"put", 
    #   "authenticity_token"=>"Hc6flOyE2MmMdCvq89P0lJFE3fnaP2PuHWyA2hMxC6z+M802t9sQeeQ9uosuzxI2DOErVyhgd9gEIs1X9aoXqQ==", 
    #   "orderBy"=>"keep", # reset, released 
    #   "commit"=>"一括変更", 
    #   "actor_id"=>"778", 
    #   "participant_id"=>"777", 
    #   "controller"=>"actors", 
    #   "action"=>"bulk"
    # }    
    actorId = params[:actor_id].to_i
    participantId = params[:participant_id].to_i
    # オーダーをセット
    if params[:orderBy].blank?
      orderBy = "keep"
    else
      orderBy = params[:orderBy] # keep, reset, released
    end
    # 編集画面と同じ並びでcastingsを取り出し
    message = "一括更新しました" # ダミー
    if orderBy == "released"
      Casting.setWorkOrdersByRelease(actorId)
      i = 0
      Casting.each_by_work_order(actorId) do |casting|
        i += 1
        casting.work_order = i
        # Castingをsave!
        casting.save!
      end
      message = "公開日順としました"
    else
      i = 0
      Casting.each_by_work_order(actorId) do |casting|
        # その順番で入力パラメータのwork_orderNを特定し、その値を新しいwork_order値として
        i += 1
        if orderBy == "keep"
          if params["work_order" + i.to_s].present? # 入力があるものだけセットして更新
            newOrder = params["work_order" + i.to_s].to_i      
            dbgLog("newOrder", newOrder)
            casting.work_order = newOrder
          else
            casting.work_order = nil # ないときはnilをセットして
          end          
          message = "指示どおり更新しました"
        else # "reset" 
          casting.work_order = nil # 全件のオーダーをリセットして
          message = "クリアしました"
        end
        # Castingをsave!
        casting.save!
      end    
    end
    redirect_to participant_path(:id => participantId), notice: '出演作品順序を' + message
  end



  # DELETE /actors/1
  # DELETE /actors/1.json
  def destroy
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # @actor = Actor.find(params[:actor_id].to_i)
    @participant = Participant.find(params[:participant_id])
    # Castingを特定し
    @casting = Casting.find(params[:casting_id])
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
    # Participant#showへ
    redirect_to participant_path(:id => @participant.id), alert: '出演作品を取消しました'   
    return
  end

  private

    # Use callbacks to share common setup or constraints between actions.
    def set_actor
      @actor = Actor.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def actor_params
      params.fetch(:actor, {})
    end

end
