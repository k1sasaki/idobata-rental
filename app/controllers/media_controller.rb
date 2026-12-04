class MediaController < ApplicationController
  before_action :set_medium, only: [:edit, :update, :destroy] # showを除く
  before_action :check_areYouOwner, only: [:new, :create, :edit, :update, :destroy, :order, :confirm, :purchase]  
  # GET /media
  # GET /media.json
  def index
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # セッションを破棄
    session.delete(:prevParams)

    @media = Medium.all.order(medium_kind: "DESC").order(identity_name: "ASC")
      .paginate(page: params[:page], per_page: LINE_LIMIT20)
    @rekords = Rekord.where.not(:medium_id => nil)
    @recordedBrands = Medium.recordedBrands
    @highlightId = params[:highlight_id].presence&.to_i
    # render :layout => "layouts/listLayout"  
  end

  # GET /media/pointAt?brand=xxx (採番支援) または ?medium_id=xxx (詳細画面からの復帰)
  def pointAt
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)
    if params[:brand].present?
      # 採番支援:選んだブランドの末尾(一番大きい番号)が見えるページへ
      targetKind = MediumKind::RECORDED
      targetIdentityName = params[:brand] + "~" # ~はどの実在の番号よりも後ろにソートされる番兵
      # そのブランドの実在する最後の1枚(一番大きい番号)をハイライト対象にする
      highlightMedium = Medium.where(:medium_kind => MediumKind::RECORDED)
        .where("identity_name LIKE ?", params[:brand] + "%")
        .order(identity_name: "DESC").first
    else
      # 詳細画面の「一覧へ」:その媒体自身の位置へ
      highlightMedium = Medium.find(params[:medium_id])
      targetKind = highlightMedium.medium_kind
      targetIdentityName = highlightMedium.identity_name
    end
    targetPage = pageForTarget(targetKind, targetIdentityName)
    dbgLog("targetPage", targetPage)
    if highlightMedium.present?
      redirect_to media_path(:page => targetPage, :highlight_id => highlightMedium.id)
    else
      redirect_to media_path(:page => targetPage)
    end
  end

  # GET /media/1
  # GET /media/1.json
  def show
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"controller"=>"media", "action"=>"show", "id"=>"1302", :mediumName => xxx999 }
    # 媒体名があるときは、媒体名から媒体を求める
    if params[:mediumName].present?
      @medium = Medium.where(:identity_name => params[:mediumName]).first
    else
      @medium = Medium.find(params[:id])
    end
    @rekords = Rekord.where(:medium_id => @medium.id)
    render :layout => "layouts/listLayout" 
  end

  # GET /media/new
  def new
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    @medium = Medium.new
    render :layout => "layouts/listLayout" 
  end

  # GET /media/1/edit
  def edit
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    if @medium.bought_day_id.present? && @medium.bought_day_id != 0 
      @bought_day = Thatday.find(@medium.bought_day_id)
    else
      @bought_day = nil      
    end
    render :layout => "layouts/listLayout" 
  end

  # POST /media
  # POST /media.json
  def create
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"utf8"=>"✓", "authenticity_token"=>"fncM...Vg==", 
    #           "medium"=>{
    #                       "identity_name"=>"Vertex012", "medium_kind"=>"RECORDED", "medium_type"=>"BR", "size"=>"", "storage_site"=>""
    #            }, "bought_day_year"=>"2020", "bought_day_month"=>"12", "bought_day_day"=>"11", "commit"=>"登録", "controller"=>"media", "action"=>"create"}
    if params[:medium][:identity_name].blank?
      # 識別名がないときは、やり直し
      redirect_to new_medium_path, :alert => "識別番号は必須です!"
      return
    elsif Medium.where(:identity_name => params[:medium][:identity_name]).count > 0
      # 識別名が重複するときも、やり直し
      redirect_to new_medium_path, :alert => "同じ識別名のメディアがすでにあります!"
      return
    end
    @medium = Medium.new(medium_params)
    @medium.bought_day_id = resetDate(Useday::BOUGHT_DAY, "bought_day", @medium.bought_day_id, params)

    respond_to do |format|
      if @medium.save
        format.html { redirect_to @medium, notice: '媒体を追加しました' }
        format.json { render :show, status: :created, location: @medium }
      else
        format.html { render :new }
        format.json { render json: @medium.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /media/1
  # PATCH/PUT /media/1.json
  def update
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # 入庫日が変わってれば差し替え
    @medium.bought_day_id = resetDate(Useday::BOUGHT_DAY, "bought_day", @medium.bought_day_id, params)
    respond_to do |format|
      if @medium.update(medium_params)
        format.html { redirect_to @medium, notice: '媒体情報を変更しました' }
        format.json { render :show, status: :ok, location: @medium }
      else
        format.html { render :edit }
        format.json { render json: @medium.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /media/1
  # DELETE /media/1.json
  def destroy
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    @medium.destroy
    respond_to do |format|
      format.html { redirect_to media_url, notice: '媒体を削除しました' }
      format.json { head :no_content }
    end
  end

  # GET    /media/order(.:format)
  def order
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)

    render :layout => "layouts/listLayout" 
  end

  # POST   /media/confirm(.:format)
  def confirm
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    messages = Array.new
    # params:= {"ident_prefix"=>"Max", "ident_from"=>"1", "ident_to"=>"500", 
    #           "medium_kind"=>"RECORDED", "medium_type"=>"BR", "size"=>"25", 
    #           "bought_day_year"=>"2020", "bought_day_month"=>"10", "bought_day_day"=>"28", 
    #           "storage_site"=>"{:value=>nil}"}
    if params[:ident_prefix].blank?
      messages.push("prefixが空です")
    end
    if params[:ident_from].blank?
      messages.push("開始番号が不明です")
    else
      from = params[:ident_from].to_i
    end
    if params[:ident_to].blank?
      messages.push("終了番号が不明です")
    else
      from_nod = params[:ident_from].size
      to_nod = params[:ident_to].size
      nod = (from_nod > to_nod) ? from_nod : to_nod # nodは桁数。from/toの長い方。Number of digits
      if nod > 4 
        messages.push("範囲は3桁まで")
      end
      to = params[:ident_to].to_i
    end
    prefix = params[:ident_prefix]
    if messages.size == 0
      if from >= to 
        messages.push("範囲が不明です")
      end

      i = from
      until i > to
        suffix = fillLeadingZero(i, nod) # nodは桁数
        currentId = prefix + suffix
        if Medium.where(:identity_name => currentId).size > 0
          messages.push("範囲内のメディアがすでにあります。" + currentId + "など")
          break
        end
        i += 1
      end
    end
    if messages.size > 0
      # order画面を再表示
      #redirect_to order_media_path, alert: messages
      flash.now[:alert] = expandStringArray(messages, "、")
      render :action => "order"
      return
    end
    # そのままセッションにも待避
    params[:ident_from] = fillLeadingZero(from, nod) # 桁数を合わせて
    params[:ident_to] = fillLeadingZero(to, nod) # 桁数を合わせて
    session[:prevParams] = params
    # purchase画面の表示
    render :layout => "layouts/listLayout" 
  end

  def purchase
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    dbgLog("session[:prevParams]", session[:prevParams])

    if session[:prevParams].present?
      nod = session[:prevParams]["ident_to"].size
      from = session[:prevParams]["ident_from"].to_i
      to = session[:prevParams]["ident_to"].to_i
      prefix = session[:prevParams]["ident_prefix"]
      number = to - from + 1
      i = from
      until i > to
        suffix = fillLeadingZero(i,nod)
        currentId = prefix + suffix
        aMedium = Medium.new
        aMedium.identity_name = currentId
        aMedium.medium_kind = session[:prevParams]["medium_kind"]
        aMedium.medium_type = session[:prevParams]["medium_type"]
        aMedium.size = session[:prevParams]["size"]
        bought_day = Thatday.new
        bought_day.setThatday(
          session[:prevParams]["bought_day_year"], 
          session[:prevParams]["bought_day_month"], 
          session[:prevParams]["bought_day_day"]
        )
        bought_day.setUse(Useday::BOUGHT_DAY)
        aMedium.bought_day_id = bought_day.id
        aMedium.storage_site = session[:prevParams]["storage_site"]
        aMedium.save!

        i += 1
      end
    else
      redirect_to media_path, alert:"セッションタイムアウト" 
      return 
    end
    redirect_to media_path, notice: (number.to_s + "枚を、追加しました")
  end

  private
    # 指定した(medium_kind, identity_name)が並び順(medium_kind DESC, identity_name ASC)の
    # 中で何位に来るかをDBに数えさせ、該当ページ番号を返す。SOLDはRECORDEDより先に
    # ソートされる(文字列としてSOLD > RECORDEDなのでDESCで先頭に来る)ため場合分けする。
    def pageForTarget(targetKind, targetIdentityName)
      if targetKind == MediumKind::SOLD
        rank = Medium.where(:medium_kind => MediumKind::SOLD).where("identity_name < ?", targetIdentityName).count
      else
        rank = Medium.where(:medium_kind => MediumKind::SOLD).count +
          Medium.where(:medium_kind => MediumKind::RECORDED).where("identity_name < ?", targetIdentityName).count
      end
      dbgLog("rank", rank)
      return (rank / LINE_LIMIT20.to_f).floor + 1
    end

    # Use callbacks to share common setup or constraints between actions.
    def set_medium
      @medium = Medium.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def medium_params
      params.require(:medium).permit(:identity_name, :medium_kind, :medium_type, :size, :bought_day_id, :storage_site)
    end
end
