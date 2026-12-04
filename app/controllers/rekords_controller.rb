class RekordsController < ApplicationController
  before_action :set_rekord, only: [:show, :edit, :update, :destroy]
  before_action :check_areYouOwner, only: [:new, :create, :edit, :update, :destroy, :replace]

  # GET /rekords
  # GET /rekords.json
  def index
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)

    # rekord.id=>rekorded_dayの日付はハッシュを作る
    @rekord2RekordedDay = Rekord.buildId2RekordedDay()
    # rekord.id=>meda.identity_name || temp_medium_nameもハッシュを持つ
    @rekord2MediumName = Rekord.buildId2MediumName()

    if params[:work_id].present?
      # 特定の作品だけなら
      workId = params[:work_id].to_i
      @work = Work.find(workId)
      @rekords = Rekord.where(:work_id => workId)
      
    else
      # 全件なら、RekordとWorkをJOINしてworks.akaでsort
      # JOIN後、必要なのは
      #   rekords.id, language, super_language, play_time, condition, density
      #   works.aka, sub_title, 

      query = "SELECT
                rekords.id, rekords.language, rekords.super_language, rekords.play_time, rekords.condition, rekords.density, rekords.position, rekords.work_id, 
                rekords.medium_id, rekords.temp_medium_name, rekords.rekorded_day_id, rekords.condition, 
                works.aka AS aka, works.sub_title AS sub_title 
                FROM rekords 
                LEFT JOIN works ON rekords.work_id = works.id 
                ORDER BY aka, sub_title 
              " 
      page = (params[:page].presence || 1).to_i
      totalCount = ActiveRecord::Base.connection.select_value("SELECT count(*) FROM (#{query}) AS sub").to_i
      offset = (page - 1) * LINE_LIMIT10
      rows = Rekord.find_by_sql(query + " LIMIT #{LINE_LIMIT10} OFFSET #{offset}")
      @rekords = WillPaginate::Collection.create(page, LINE_LIMIT10, totalCount) { |pager| pager.replace(rows) }

      respond_to do |format|
        format.html
      end    
    end
    # 作品リスト(付替用)
    @selectionList = Work.buildSelectionListByName()

    render :layout => "layouts/listLayout"  
  end

  # POST   /rekords/:rekord_id/replace(.:format)  
  def replace # 作品を付け替える
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"utf8"=>"✓", "authenticity_token"=>"xA4DV...", 
    #           "work_id"=>"211", "commit"=>"付替", "controller"=>"rekords", "action"=>"replace", "rekord_id"=>"37"}    
    @rekord = Rekord.find(params[:rekord_id])
    workId = params[:work_id].to_i
    @rekord.work_id = workId # 付替先作品
    # 録画日が空なら、移行されたままなので、
    if @rekord.rekorded_day_id.blank? || @rekord.rekorded_day_id == 0
      rekordedDay = Thatday.new
      rekordedDay.initAndSave(Useday::REKORDED_DAY)
      rekordedDay.setExactly(@rekord.updated_at)
      @rekord.rekorded_day_id = rekordedDay.id 
      dbgLog("リセットbyUpdated_at", params)
    end
    @rekord.save!
    # Work#show画面を表示
    redirect_to work_path(:id => @rekord.work_id), notice: '入手記録が付替わりました' 
    return
  end

  # GET /rekords/1
  # GET /rekords/1.json
  def show
  end

  # GET /rekords/new
  def new
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    @work = Work.find(params[:work_id].to_i)
    @media = Medium.order(identity_name: "ASC")
    @rekord = Rekord.new

  end

  # GET /rekords/1/edit
  def edit
    # @rekord = Rekord.find(params[:id])
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    @work = Work.find(params[:work_id].to_i)
    @media = Medium.order(identity_name: "ASC")
    # 移行処置。ないときは更新日から作ってしまう
    if @rekord.rekorded_day_id.present? && @rekord.rekorded_day_id != 0
      @rekorded_day = Thatday.find(@rekord.rekorded_day_id)
    else
      @rekorded_day = Thatday.new
      @rekorded_day.initAndSave(Useday::REKORDED_DAY)
      @rekorded_day.setExactly(@rekord.updated_at)

      dbgLog("@rekorded_day", @rekorded_day.getThatday())

    end


  end

  # POST /rekords
  # POST /rekords.json
  def create
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"utf8"=>"✓", "authenticity_token"=>"xiWxxxxx", "rekorded_day_year"=>"2020", "rekorded_day_month"=>"12", "rekorded_day_day"=>"18", 
    #           "rekord"=>{"language"=>"EN", "super_language"=>"JA", "play_time"=>"120", "density"=>"DR", "condition"=>"0", 
    #                       "temp_medium_name"=>"test001", "position"=>"1", "work_id"=>"207"}, 
    #           "medium"=>{"medium_id"=>"171"}, 
    #           "commit"=>"入手した", "controller"=>"rekords", "action"=>"create"}
    @rekord = Rekord.new(rekord_params)
    dbgLog("@rekord", @rekord.inspect())
    workId = @rekord.work_id
    # 観た日をセット
    @rekord.rekorded_day_id = resetDate(Useday::REKORDED_DAY, "rekorded_day", @rekord.rekorded_day_id, params)
    # 媒体はプルダウン優先。どちらも空ならTmp99999999999
    setMediumName()
    @rekord.save!
    # Work#show画面を表示
    redirect_to work_path(:id => workId), notice: '入手記録を追加しました' 
    return
  end

  # PATCH/PUT /rekords/1
  # PATCH/PUT /rekords/1.json
  def update
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"utf8"=>"✓", "_method"=>"patch", "authenticity_token"=>"vSV5Nk..", "rekorded_day_year"=>"2014", "rekorded_day_month"=>"1", "rekorded_day_day"=>"", 
    #           "rekord"=>{"language"=>"EN", "super_language"=>"JA", "play_time"=>"120", "density"=>"DR", "condition"=>"0", 
    #                       "temp_medium_name"=>"Blue-Ray:025", "position"=>"1", "work_id"=>"3"}, 
    #           "medium"=>{"medium_id"=>"115"}, 
    #           "commit"=>"変更する", "controller"=>"rekords", "action"=>"update", "id"=>"8"}
    @rekord.update(rekord_params)
    workId = @rekord.work_id
    # 観た日をリセット
    @rekord.rekorded_day_id = resetDate(Useday::REKORDED_DAY, "rekorded_day", @rekord.rekorded_day_id, params)
    # 媒体はプルダウン優先。どちらも空ならTmp99999999999
    setMediumName()
    @rekord.save!
    # Work#show画面を表示
    redirect_to work_path(:id => workId), notice: '入手記録を変更しました' 
    return
  end

  # DELETE /rekords/1
  # DELETE /rekords/1.json
  def destroy
    @rekord.destroy
    # 特定のWorkからの削除のときは、Work#showへ
    if params[:work_id].present?
      workId = params[:work_id].to_i
      redirect_to work_path(:id => workId), notice: '入手記録を削除しました'
      return
    end
    # そうでないときは、記録一覧へ
    respond_to do |format|
      format.html { redirect_to rekords_url, notice: '入手記録を削除しました' }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_rekord
      @rekord = Rekord.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def rekord_params
      params.require(:rekord).permit(:position, :language, :super_language, :play_time, :density, :work_id, :medium_id, :temp_medium_name, :rekorded_day_id, :condition )
    end


    def setMediumName()
      # 媒体はプルダウン優先。どちらも空ならTmp99999999999
      @rekord.temp_medium_name = "Tmp" + Time.now.strftime("%Y%m%d%H%M%S")
      @rekord.medium_id = nil
      if params[:medium].present?
        if params[:medium][:medium_id].present?
          @rekord.medium_id = params[:medium][:medium_id].to_i
          @rekord.temp_medium_name = nil
          return
        else
          if params[:rekord][:temp_medium_name].present?
            @rekord.temp_medium_name = params[:rekord][:temp_medium_name]
          end
        end
      else
        if params[:rekord][:temp_medium_name].present?
          @rekord.temp_medium_name = params[:rekord][:temp_medium_name]
        end
      end
    end

end
