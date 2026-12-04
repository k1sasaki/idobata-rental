class RelativelinksController < ApplicationController
  before_action :set_relativelink, only: [:show, :update, :destroy] # :edit, :bulk
  before_action :check_areYouOwner, only: [:new, :add, :register, :create, :edit, :update, :destroy]

  # GET /relativelinks
  # GET /relativelinks.json
  def index
    @relativelinks = Relativelink.order(work_id: "ASC").order(participant_id: "ASC").order(order: "ASC")
    render :layout => "layouts/listLayout"  
  end

  # GET /relativelinks/1
  # GET /relativelinks/1.json
  def show
  end

  # GET /relativelinks/new
  def new
    @relativelink = Relativelink.new
  end

  # GET    /relativelinks/:relativelink_id/add(.:format)
  def add
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    if isWorkLink?
      @work = Work.find(params[:work_id])
      # 登録済みのリンク
      @relativelinks =  Relativelink.where(:work_id => @work.id)
    else
      @participant = Participant.find(params[:participant_id])
      # 登録済みのリンク
      @relativelinks =  Relativelink.where(:participant_id => @participant.id)
    end
    # 検索情報も付与
    # add画面を表示する
  end

  # GET /relativelinks/1/edit
  def edit
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    if isWorkLink?
      workId = params[:work_id].to_i
      @work = Work.find(workId)
      @relativelinks = Relativelink.where(:work_id => @work.id).order(order: "ASC") 
    else
      participantId = params[:participant_id].to_i
      @participant = Participant.find(participantId)
      @relativelinks = Relativelink.where(:participant_id => @participant.id).order(order: "ASC")  
    end
  

    # 検索情報も付与
    # 編集画面を表示する
  end

  # POST /relativelinks
  # POST /relativelinks.json
  def create
    @relativelink = Relativelink.new(relativelink_params)

    respond_to do |format|
      if @relativelink.save
        format.html { redirect_to @relativelink, notice: 'リンクを追加しました' }
        format.json { render :show, status: :created, location: @relativelink }
      else
        format.html { render :new }
        format.json { render json: @relativelink.errors, status: :unprocessable_entity }
      end
    end
  end

  #  POST   /relativelinks/:relativelink_id/register(.:format)
  def register
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"order"=>"3", "name"=>"オフィシャルサイト", "url"=>"http://www.google.co.jp", "work_id"=>"3", "participant_id"=>", "relativelink_id"=>"0"}
    order = params[:order]
    name = params[:name]
    selectedName = params[:selected_name]
    url = params[:url]
    #
    if isWorkLink?
      workId = params[:work_id]
      # RelativeLinkを作り
      relativelink = Relativelink.new
      # work_idをセット
      relativelink.work_id = workId
      relativelink.participant_id = nil
      # リンク情報をセット
      alert = setupLink(relativelink, params)
      dbgLog("alert", alert)
      if alert.blank?
        # Work#show画面を表示
        redirect_to work_path(:id => workId), notice: 'リンクを書き換えました' 
        return
      else
        redirect_to work_path(:id => workId), alert: alert
        return
      end
    else
      participantId = params[:participant_id]
      # RelativeLinkを作り
      relativelink = Relativelink.new
      # participant_idをセット
      relativelink.participant_id = participantId
      relativelink.work_id = nil
      # リンク情報をセット
      alert = setupLink(relativelink, params)
      if alert.blank?
        # Participant#show画面を表示
        redirect_to participant_path(:id => participantId), notice: 'リンクを書き換えました' 
        return
      else
        redirect_to participant_path(:id => participantId), alert: alert
        return
      end
    end
  end

  # PATCH/PUT /relativelinks/1
  # PATCH/PUT /relativelinks/1.json
  def update
    # @relativelink = Relativelink.find(params[:id])
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"order"=>"0", "name"=>"local", "url"=>"http://localhost", "selected_name"=>"Wikipedia", "id"=>"3"}
    order = params[:order]
    name = params[:name]
    remarks = params[:remarks]
    selectedName = params[:selected_name]
    url = params[:url]
    # @relativelink.update(relativelink_params) # 個別に書き換えるので
    # nameがあれば優先。どちらも空なら異常終了
    if name.blank?
      if selectedName.blank?
        if amIAwork?
          redirect_to work_path(:id => @relativelink.work_id), alert: '空は許されません!!'
        else
          redirect_to participant_path(:id => @relativelink.participant_id), alert: '空は許されません!!'
        end
        return
      else
        name = selectedName
      end
    end
    # urlが空ならそれも異常終了
    if url.blank?
      if amIAwork?
        redirect_to work_path(:id => @relativelink.work_id), alert: '空は許されません!!'
      else
        redirect_to participant_path(:id => @relativelink.participant_id), alert: '空は許されません!!'
      end
      return
    else
      @relativelink.order = order
      @relativelink.name = name
      @relativelink.url = url
      @relativelink.remarks = remarks
      @relativelink.save!
      if amIAwork?
        redirect_to work_path(:id => @relativelink.work_id), notice: 'リンクを書き換えました'
      else
        redirect_to participant_path(:id => @relativelink.participant_id), notice: 'リンクを書き換えました'
      end
      return
    end
  end

  # PUT    /relativelinks/bulk(.:format) 
  def bulk
    # 一括変更は順序だけ
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= 
    if isWorkLink?
      # 作品のリンク
      workId = params[:work_id].to_i
      # 編集画面と同じ並びでrelativelinksを取り出し
      i = 0
      Relativelink.where(:work_id => workId).order(order: "ASC").each do |relativelink|
      # その順番で入力パラメータのorderNを特定し、その値を新しいorder値として
        i += 1
        newOrder = params["order" + i.to_s].to_i
        dbgLog("newOrder", newOrder)
        relativelink.order = newOrder
        # Relativelinkを更新
        relativelink.save! 
      end  
    else
      # 人物のリンク
      participantId = params[:participant_id].to_i
      # 編集画面と同じ並びでrelativelinksを取り出し
      i = 0
      Relativelink.where(:participant_id => participantId).order(order: "ASC").each do |relativelink|
        # その順番で入力パラメータのorderNを特定し、その値を新しいorder値として
        i += 1
        newOrder = params["order" + i.to_s].to_i
        dbgLog("newOrder", newOrder)
        relativelink.order = newOrder
        # Relativelinkを更新
        relativelink.save!
      end
    end
    if isWorkLink?
      redirect_to work_path(:id => workId), notice: 'リンク順序を一括更新しました'
    else
      redirect_to participant_path(:id => participantId), notice: 'リンク順序を一括更新しました'
    end

  end

  # DELETE /relativelinks/1
  # DELETE /relativelinks/1.json
  def destroy
    @relativelink.destroy

    if amIAwork?
      redirect_to work_path(:id => @relativelink.work_id), notice: 'リンクを削除しました'
    else
      redirect_to participant_path(:id => @relativelink.participant_id), notice: 'リンクを削除しました'
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_relativelink
      dbgTitle(controller_name, action_name, "set_relativelink")    
      dbgLog("params", params)
        
      @relativelink = Relativelink.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def relativelink_params
      params.require(:relativelink).permit(:name, :url, :remarks, :order, :work_id, :participant_id)
    end

    def isWorkLink?()
      return params[:work_id].present?
    end

    def isParticipantLink?()
      return params[:participant_id].present?
    end

    def amIAwork?
      return @relativelink.work_id.present?
    end

    def amIAparticipant?
      return @relativelink.participant_id.present?
    end

    def setupLink(relativelink, params)
      # 戻り値はアラート。正常ならnil
      # relativelink.work_id/participant_idは設定済み
      # paramsの取り出し
      order = params[:order]
      name = params[:name]
      remarks = params[:remarks]
      selectedName = params[:selected_name]
      url = params[:url]
      # リフレットでorder指定がないときは、99に
      if (selectedName == REFLET) && order.blank?
        order = "99"
      end
      # order, urlをセット
      if order.blank?
        relativelink.order = nil
      else
        relativelink.order = order
      end
      relativelink.url = url
      if name.present?
        # nameがあればそれを
        relativelink.name = name
      else
        # 空なら、selected_nameをセット
        relativelink.name = selectedName
      end
      # nameとurlの空は許されない
      if relativelink.name.blank? || relativelink.url.blank?
        return '空は許されません!!'
      else
        # RelativeLinkをsave!
        relativelink.save!
        return nil
      end
    end

end
