class AppreciationsController < ApplicationController
  before_action :set_appreciation, only: [:show, :edit, :update, :destroy]
  before_action :check_areYouFamiliar, only: [:new, :create, :edit, :update, :destroy]

  # GET /appreciations
  # GET /appreciations.json
  def index
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # 全件なら、params[:work_id], params[:user_id]なし
    if params[:work_id].present?
      workId = params[:work_id].to_i
      @work = Work.find(workId)
      @appreciations = Appreciation.where(:work_id => workId)
    elsif params[:user_id].present?
      # ユーザ指定なら、その人の記録だけ。観た日順でなく、書き込んだ日の降順
      userId = params[:user_id].to_i
      @user = User.find(userId) # viewへユーザ指定とわかるように伝えるため
      @appreciations = Appreciation.where(:user_id => userId).order(id: "DESC")
    else
      # sawdayでThatdayとJOINして、そのexact_dayの降順
      if params[:select].present?
        sawDayCertainly = params[:select]
      else
        sawDayCertainly = ""
      end
      query = buildQuery(sawDayCertainly)
      @appreciations = Appreciation.find_by_sql(query)
    end
    render :layout => "layouts/listLayout"      
    
  end

  # GET /appreciations/1
  # GET /appreciations/1.json
  def show
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
  end

  # GET /appreciations/new
  def new
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    @work = Work.find(params[:work_id].to_i)

    @appreciation = Appreciation.new
    # すでにある記録も見せるために
    @appreciations = Appreciation.where(:work_id => @work.id)
    # 観た日をセット
    @appreciation.saw_day_id = resetDate(Useday::SAW_DAY, "saw_day", @appreciation.saw_day_id, params)
    @sawday = Thatday.find(@appreciation.saw_day_id)
    @sawday.setExactly(Date.today)
    # 登場するCharacterを集める
    # 対象はこの作品と関連するもの
    target = @work.id
    # Characterをcredit_order順に取り出す      
    query = "SELECT
             characters.id, characters.temp_part_name, characters.desc, characters.nifty_words, characters.skill, characters.feature,  
             castings.work_id, castings.credit_order  
             FROM characters INNER JOIN castings ON characters.id = castings.character_id 
             WHERE characters.temp_part_name IS NOT NULL AND castings.work_id = ?
             ORDER BY castings.credit_order ASC" 
    @characters = Character.find_by_sql([query, target])
    #dbgLog("@works", @characters.inspect)
    # 直前の検索結果を復元
  end

  # GET /appreciations/1/edit
  def edit
    # @appreciation = Appreciation.find(params[:id])
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    @sawday = Thatday.find(@appreciation.saw_day_id)
    @work = Work.find(params[:work_id].to_i)
    # 登場するCharacterを集める
    # 対象はこの作品と関連するもの
    target = @work.id
    # Characterをcredit_order順に取り出す      
    query = "SELECT
             characters.id, characters.temp_part_name, characters.desc, characters.nifty_words, characters.skill, characters.feature,  
             castings.work_id, castings.credit_order  
             FROM characters INNER JOIN castings ON characters.id = castings.character_id 
             WHERE characters.temp_part_name IS NOT NULL AND castings.work_id = ?
             ORDER BY castings.credit_order ASC" 
    @characters = Character.find_by_sql([query, target])
    #dbgLog("@works", @characters.inspect)
    # 直前の検索結果を復元
  end

  # POST /appreciations
  # POST /appreciations.json
  def create
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {appreciation"=>
    #             {"means"=>"ON_DEMAND", "evaluation"=>"1", "memo"=>"これでどう", "work_id"=>"6", "user_id"=>""}, 
    #           "saw_day_year"=>"2020", "saw_day_month"=>"", "saw_day_day"=>"","saw_day_id"=>"2384"}
    workId = params[:appreciation][:work_id].to_i
    sawdayId = params[:saw_day_id].to_i
    @appreciation = Appreciation.new(appreciation_params)
    # 観た日をセット
    @appreciation.saw_day_id = resetDate(Useday::SAW_DAY, "saw_day", sawdayId, params)
    # おなじみさんからの書き込みなら、user_idをセット
    if amIfamiliar?
      @appreciation.user_id = session[:amIfamiliar].to_i
    end
    @appreciation.save!
    # Work#show画面を表示
    redirect_to work_path(:id => workId), notice: '鑑賞記録を追加しました'
    return
  end

  # PATCH/PUT /appreciations/1
  # PATCH/PUT /appreciations/1.json
  def update
    # @appreciation = Appreciation.find(params[:id])
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"appreciation"=>
    #              {"means"=>"BROADCAST", "evaluation"=>"0", "memo"=>"Amazon", "work_id"=>"7", "user_id"=>""}, 
    #         "saw_day_year"=>"2020", "saw_day_month"=>"10", "saw_day_day"=>"", "id"=>"2"}
    workId = params[:appreciation][:work_id].to_i
    @appreciation.update(appreciation_params)
    # 観た日を変更
    @appreciation.saw_day_id = resetDate(Useday::SAW_DAY, "saw_day", @appreciation.saw_day_id, params)
    # おなじみさんからの書き込みなら、user_idをセット
    if amIfamiliar?
      @appreciation.user_id = session[:amIfamiliar].to_i
    end
    @appreciation.save!
    # Work#show画面を表示
    redirect_to work_path(:id => workId), notice: '鑑賞記録を変更しました'
    return
  end

  # DELETE /appreciations/1
  # DELETE /appreciations/1.json
  def destroy
    # @appreciation = Appreciation.find(params[:id])
    @appreciation.destroy
    if params[:work_id].present?
      # 特定のWorkからの削除のときは、Work#showへ
      workId = params[:work_id].to_i
      redirect_to work_path(:id => workId), notice: '鑑賞記録を削除しました'
      return
    elsif params[:user_id].present?
      # 特定のUserからの削除のときは、そのUser分を再度指定して一覧を
      redirect_to appreciations_url(:user_id => params[:user_id].to_i), notice: '鑑賞記録を削除しました' 
      return
    else
      respond_to do |format|
        format.html { redirect_to appreciations_url, notice: '鑑賞記録を削除しました' }
        format.json { head :no_content }
      end
    end
  end

  private

    def buildQuery(sawDayCertainly)
      whereClause = "WHERE thatdays.exact_day IS NOT NULL" # exact_dayがNULLでないものだけを対象にする
      if sawDayCertainly.present?
        # 指定があれば、指定のとおり
        whereClause += " AND thatdays.certainly = '#{sawDayCertainly}' "
      else
        # 指定がなければ全件
        whereClause += ""
      end
      dbgLog("whereClause", whereClause)
      # sawdayでThatdayとJOINして、そのexact_dayの降順
      return  "SELECT 
                appreciations.id AS id, appreciations.means, appreciations.evaluation, appreciations.memo, appreciations.work_id, appreciations.user_id, appreciations.saw_day_id, 
                thatdays.exact_day, thatdays.certainly
                FROM appreciations
                LEFT JOIN thatdays ON appreciations.saw_day_id = thatdays.id 
                #{whereClause}
                ORDER BY thatdays.exact_day DESC " 
    end



    # Use callbacks to share common setup or constraints between actions.
    def set_appreciation
      @appreciation = Appreciation.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def appreciation_params
      params.require(:appreciation).permit(:means, :saw_day_id, :evaluation, :memo, :work_id, :user_id)
    end

end
