class ThatdaysController < ApplicationController
  before_action :set_thatday, only: [:show, :edit, :update, :destroy]
  before_action :check_areYouOwner, only: [:new, :create, :edit, :update, :destroy]  

  # GET /thatdays
  # GET /thatdays.json
	def index
		# Thatday全件を関連しているオブジェクトと接続して得るには、関連名でincludesすることでよい。
		# なお鑑賞日と記録日については、その作品名も必要なので、それらもさらにincludesする
		allThatdays = Thatday.includes(:work, :born_participant, :died_participant, :appreciation, :rekord, :medium)
		                      .includes(appreciation: :work, rekord: :work)
		                      .order(id: "ASC")
		# includeあったものとなかったものを振り分ける。結果は配列であることに注意
		referenced, @floatingDays = allThatdays.partition { |t| t.getPreloadedReferedRecord().present? }
		# 通常分はpagenateする。浮遊分ははpagenateしない
    page = (params[:page] || 1).to_i
    offset = (page - 1) * LINE_LIMIT10
    @thatdays = WillPaginate::Collection
      .create(page, LINE_LIMIT10, referenced.length) { |pager| pager.replace(referenced[offset, LINE_LIMIT10] || []) }

    # これらをviewに渡せば、該当レコードは@xxxxに取り込まれているので、一回のループで出力するだけで、そのときテーブルアクセスは生じない
	end

  # GET /thatdays/1
  # GET /thatdays/1.json
  def show
  end

  # GET /thatdays/new
  def new
    @thatday = Thatday.new
  end

  # GET /thatdays/1/edit
  def edit
  end

  # POST /thatdays
  # POST /thatdays.json
  def create
    @thatday = Thatday.new(thatday_params)

    respond_to do |format|
      if @thatday.save
        format.html { redirect_to @thatday, notice: '日付を追加しました' }
        format.json { render :show, status: :created, location: @thatday }
      else
        format.html { render :new }
        format.json { render json: @thatday.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /thatdays/1
  # PATCH/PUT /thatdays/1.json
  def update
    respond_to do |format|
      if @thatday.update(thatday_params)
        format.html { redirect_to @thatday, notice: '日付を変更しました' }
        format.json { render :show, status: :ok, location: @thatday }
      else
        format.html { render :edit }
        format.json { render json: @thatday.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /thatdays/1
  # DELETE /thatdays/1.json
  def destroy
    @thatday.destroy
    respond_to do |format|
      format.html { redirect_to thatdays_url, notice: '日付を削除しました' }
      format.json { head :no_content }
    end
  end

  # # POST    /thatdays/delete_all(.:format)  
  # def delete_all
  #   dbgTitle(controller_name, action_name, "enter")    
  #   dbgLog("params", params)

  #   allDays = Thatday.order(id: "ASC")
  #   dbgLog("allDates.count", allDays.count)

  #   query = "SELECT
  #           thatdays.id, thatdays.use   
  #           FROM thatdays INNER JOIN works ON thatdays.id = works.release_date_id
  #           " 
  #   releaseDays = Thatday.find_by_sql(query)
  #   # dbgLog("releaseDays", releaseDays.inspect())
  #   dbgLog("releaseDays.count", releaseDays.count)

  #   query = "SELECT
  #           thatdays.id, thatdays.use   
  #           FROM thatdays INNER JOIN participants ON thatdays.id = participants.birth_day_id
  #           " 
  #   birthDays = Thatday.find_by_sql(query)
  #   # dbgLog("birthDays", birthDays.inspect())
  #   dbgLog("birthDays.count", birthDays.count)

  #   query = "SELECT
  #           thatdays.id, thatdays.use   
  #           FROM thatdays INNER JOIN participants ON thatdays.id = participants.death_day_id
  #           " 
  #   deathDays = Thatday.find_by_sql(query)
  #   # dbgLog("deathDays", deathDays.inspect())
  #   dbgLog("deathDays.count", deathDays.count)

  #   basedDays = Thatday.where(:use => Useday::BASED_DAY)
  #   # dbgLog("basedDays", basedDays.inspect())
  #   dbgLog("basedDays.count", basedDays.count)

  #   query = "SELECT
  #           thatdays.id, thatdays.use   
  #           FROM thatdays INNER JOIN appreciations ON thatdays.id = appreciations.saw_day_id
  #           " 
  #   sawDays = Thatday.find_by_sql(query)
  #   # dbgLog("sawDays", sawDays.inspect())
  #   dbgLog("sawDays.count", sawDays.count)

  #   query = "SELECT
  #           thatdays.id, thatdays.use   
  #           FROM thatdays INNER JOIN rekords ON thatdays.id = rekords.rekorded_day_id
  #           " 
  #   rekordDays = Thatday.find_by_sql(query)
  #   # dbgLog("rekordDays", rekordDays.inspect())
  #   dbgLog("rekordDays.count", rekordDays.count)

  #   query = "SELECT
  #           thatdays.id, thatdays.use   
  #           FROM thatdays INNER JOIN media ON thatdays.id = media.bought_day_id
  #           " 
  #   boughtDays = Thatday.find_by_sql(query)
  #   # dbgLog("boughtDays", boughtDays.inspect())
  #   dbgLog("boughtDays.count", boughtDays.count)

  #   resultDays = allDays - 
  #         releaseDays - 
  #         birthDays - 
  #         deathDays - 
  #         basedDays -
  #         sawDays -
  #         rekordDays -
  #         boughtDays


  #   dbgLog("resultDays", resultDays)
  #   dbgLog("resultDays.count", resultDays.count)

  #   # where条件でidの配列を指定してdelete
  #   targetIds = Array.new
  #   resultDays.each do |thatday| 
  #     targetIds.push(thatday.id)
  #   end

  #   # targetDays = Thatday.find(targetIds)
  #   # dbgLog("targetDays.count", targetDays.count)
  #   targetDays = Thatday.delete(targetIds)
  #   dbgLog("targetDays", targetDays)

  # end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_thatday
      @thatday = Thatday.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def thatday_params
      params.require(:thatday).permit(:certainly, :use, :exact_day, :year, :month, :day, :years_ago, :based_day_id, :generation)
    end
end
