class CharactersController < ApplicationController
  before_action :set_character, only: [:show, :edit, :update, :destroy]
  # before_action :check_areYouOwner, only: [:new, :create, :edit, :update, :destroy]
  before_action :check_areYouFamiliar, only: [:new, :create, :edit, :update, :destroy]
  
  # GET /characters
  # GET /characters.json
  def index
    # 表示件数ぶんの俳優名をまとめて1回で取得しておく(以前はビュー側で1行ごとに
    # Casting.find→Participant.whereを呼んでおりN+1だった)
    @actor2Aka = Participant.buildActorId2Aka()
    query = queryBuildForCharacterJoinCastingsAndWork
    page = (params[:page].presence || 1).to_i
    totalCount = ActiveRecord::Base.connection.select_value("SELECT count(*) FROM (#{query}) AS sub").to_i
    offset = (page - 1) * LINE_LIMIT10
    rows = Character.find_by_sql(query + " LIMIT #{LINE_LIMIT10} OFFSET #{offset}")
    @arrayExpandCharacters = WillPaginate::Collection.create(page, LINE_LIMIT10, totalCount) { |pager| pager.replace(rows) }
    render :layout => "layouts/listLayout"  
  end

  # GET    /characters/:character_id/list_words(.:format)                                           
  def listWords
    dbgTitle(controller_name, action_name, "enter")    
    @actor2Aka = Participant.buildActorId2Aka()
    dbgLog("params", params)
    query = queryBuildForCharacterJoinCastingsAndWork

    # query = 'SELECT
    #             characters.id, characters.temp_part_name, characters.desc, characters.nifty_words, characters.skill, characters.feature, 
    #             castings.id as casting_id, castings.work_id, castings.credit_order, castings.temp_work_name, castings.actor_id, castings.temp_actor_name,
    #             works.aka, works.sub_title, works.identifier  
    #             FROM castings INNER JOIN characters ON castings.character_id = characters.id
    #                           LEFT JOIN works ON castings.work_id = works.id
    #             WHERE LENGTH(characters.temp_part_name) > 0 
    #             ORDER BY characters.temp_part_name ASC, works.aka ASC, works.sub_title ASC, works.identifier ASC, castings.work_id ASC, castings.credit_order ASC                
    #         '
    @arrayExpandCharacters = Character.find_by_sql(query)

    render :layout => "layouts/listLayout"  
  end

  # GET    /characters/:character_id/add_word(.:format)
  def addWord
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {
    #   "_method"=>"POST", 
    #   "authenticity_token"=>"xSjA...g==", 
    #   "work_id"=>"3529", 
    #   "controller"=>"characters", 
    #   "action"=>"addWord", 
    #   "character_id"=>"2514"
    # }
    @character = Character.find(params[:character_id].to_i)
    # そのキャラクタの出演作品一覧(作品名とidのハッシュで。できれば作品名順で)
    @workInfos = @character.getWorkInfos() # :name => :id, ....

    query = queryBuildForCharacterJoinCastingsAndWork
    # query = 'SELECT
    #             characters.id, characters.temp_part_name, characters.desc, characters.nifty_words, characters.skill, characters.feature, 
    #             castings.id as casting_id, castings.work_id, castings.credit_order, castings.temp_work_name, castings.actor_id, castings.temp_actor_name,
    #             works.aka, works.sub_title, works.identifier  
    #             FROM castings INNER JOIN characters ON castings.character_id = characters.id
    #                           LEFT JOIN works ON castings.work_id = works.id
    #             WHERE LENGTH(characters.temp_part_name) > 0 
    #             ORDER BY characters.temp_part_name ASC, works.aka ASC, works.sub_title ASC, works.identifier ASC, castings.work_id ASC, castings.credit_order ASC                
    #         '
    @arrayExpandCharacters = Character.find_by_sql(query)

  end

  # POST   /characters/:character_id/create_word(.:format)
  def createWord
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # そのキャラクタの粋なセリフの末尾に、今回分を追加する
    character = Character.find(params[:character_id].to_i)
    sentenceHash = Hash.new 
    sentenceHash[:work_name] = params[:work_name] 
    sentenceHash[:context] = params[:context] 
    sentenceHash[:word] = params[:word] 
    character.pushNiftyWord(sentenceHash)

    # そのキャラクタの照会画面(実は粋なセリフ一覧)にリダイレクト
    redirect_to character_path(:id => character.id), notice: '粋なセリフを追加しました。'

  end

  # GET    /characters/:character_id/edit_word(.:format) 
  def editWord
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # そのキャラクタの粋なセリフの指定番目を編集する
    @character = Character.find(params[:character_id].to_i)
    @displacement = params[:displacement].to_i # 相対位置を取り出して(0オリジン)
    # そのセリフのハッシュだけを取り出す
    @sentenceHash = @character.getNiftyWord(@displacement)
    # そのキャラクタの出演作品一覧(作品名とidのハッシュで。できれば作品名順で)
    @workInfos = @character.getWorkInfos() # :name => :id, ....

    # 表示する
  end

  # POST   /characters/:character_id/update_word(.:format)
  def updateWord
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # そのキャラクタの粋なセリフの指定番目を編集する
    character = Character.find(params[:character_id].to_i)
    displacement = params[:displacement].to_i # 相対位置を取り出して(0オリジン)
    # 入力値を取り出す
    sentenceHash = Hash.new 
    sentenceHash[:work_name] = params[:work_name] 
    sentenceHash[:context] = params[:context] 
    sentenceHash[:word] = params[:word] 
    # 
    character.replaceNiftyWordAt(displacement, sentenceHash)
    # そのキャラクタの照会画面(実は粋なセリフ一覧)にリダイレクト
    redirect_to character_path(:id => character.id), notice: (displacement + 1).to_s + '番目の、粋なセリフを編集しました。'


  end


  # DELETE /characters/:character_id/delete_word(.:format)
  def deleteWord
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # そのキャラクタの粋なセリフの指定番目を削除する
    character = Character.find(params[:character_id].to_i)
    displacement = params[:displacement].to_i # 相対位置を取り出して(0オリジン)
    firstWord = params[:firstWord] # 消されるはずのセリフ
    # 
    character.deleteAtNiftyWord(displacement)
    # そのキャラクタの照会画面(実は粋なセリフ一覧)にリダイレクト
    redirect_to character_path(:id => character.id), notice: (displacement + 1).to_s + '番目のセリフ「' + firstWord +  '」を削除しました'
  end



  # GET /characters/1
  # GET /characters/1.json
  def show
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    if params[:work_id].present?
      @work = Work.find(params[:work_id].to_i)
    else
      @work = nil
    end
    # if @character.nifty_words.present?
    #   # $以降を切り捨てる
    #   term = @character.nifty_words.split(SEPARATOR_WORK_AKA)
    #   @character.nifty_words = term[0]
    # end    
  end  

  # GET /characters/new
  def new
    @character = Character.new
  end

  # GET /characters/1/edit
  def edit
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    @work = Work.find(params[:work_id].to_i)
    if @character.nifty_words.present?
      # $以降を切り捨てる
      term = @character.nifty_words.split(SEPARATOR_WORK_AKA)
      @character.nifty_words = term[0]
    end    
  end

  # POST /characters
  # POST /characters.json
  def create
    @character = Character.new(character_params)

    respond_to do |format|
      if @character.save
        format.html { redirect_to @character, notice: '登場人物を追加しました' }
        format.json { render :show, status: :created, location: @character }
      else
        format.html { render :new }
        format.json { render json: @character.errors, status: :unprocessable_entity }
      end
    end
  end

  # PATCH/PUT /characters/1
  # PATCH/PUT /characters/1.json
  def update
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    work = Work.find(params[:work_id].to_i)
    if params[:character][:nifty_words].present? 
      # 粋なセリフが空でないとき、作品名を付加しておく
      params[:character][:nifty_words] += SEPARATOR_WORK_AKA + work.concateName()
    else
      # 粋なセリフが空ならnilとする...空白を残さない
      params[:character][:nifty_words] = nil
    end
    respond_to do |format|
      if @character.update(character_params)
        format.html { redirect_to character_path(:id => @character.id, :work_id => work.id), notice: '登場人物情報を変更しました' }
        format.json { render :show, status: :ok, location: @character }
      else
        format.html { render :edit }
        format.json { render json: @character.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /characters/1
  # DELETE /characters/1.json
  def destroy
    @character.destroy
    respond_to do |format|
      format.html { redirect_to characters_url, notice: '登場人物を削除しました' }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_character
      @character = Character.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def character_params
      params.require(:character).permit(:temp_part_name, :desc, :nifty_words, :skill, :feature)
    end


    def queryBuildForCharacterJoinCastingsAndWork()
      query = 'SELECT
          characters.id, characters.temp_part_name, characters.desc, characters.nifty_words, characters.skill, characters.feature, 
          castings.id as casting_id, castings.work_id, castings.credit_order, castings.temp_work_name, castings.actor_id, castings.temp_actor_name,
          works.aka, works.sub_title, works.identifier  
          FROM castings INNER JOIN characters ON castings.character_id = characters.id
                        LEFT JOIN works ON castings.work_id = works.id
          WHERE LENGTH(characters.temp_part_name) > 0 
          ORDER BY characters.temp_part_name ASC, works.aka ASC, works.sub_title ASC, works.identifier ASC, castings.work_id ASC, castings.credit_order ASC                
      '
      return query
    end


end
