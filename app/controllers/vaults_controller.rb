class VaultsController < ApplicationController
#  before_action :set_vault, only: [:show, :update]
#  before_action :check_areYouOwner, except: [:login, :logout, :toggle]
#  before_action :check_areYouOwner, olny: [:index]
  before_action :prepareFamiliarForm, only: [:login, :create]

  # toggle/resetSessionはworks_controller.rbに移動(2026-08-28)。
  # 認証(オーナー/PIN)とは無関係な汎用セッション操作だったため。

  # GET /vaults
  # GET /vaults.json
  def index
    @vaults = Vault.all
  end

  # GET /vaults/1
  # GET /vaults/1.json
  def show
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
  end

  # GET /vaults/login
  def login
    # サインインまたはログイン(オーナー)。同じページでファミリアの
    # サインイン/ログインもできる(観たボタンから飛ばされてきた場合は
    # workIdを引き継いで、済んだら元の作品に戻れるようにする)
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)
    @vault = Vault.first
    # ないときはサインイン扱い
    resetFamiliar()
    @familiarWorkId = params[:workId].to_i
    render :action => 'new'
  end

  # GET /vaults/logout
  def logout
    # ログアウト
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # ログアウト状態として
    resetOwner()
    resetFamiliar()    
    # ルートへ
    redirect_to root_path, notice: 'ログアウトしました'
    return
  end


  # GET /vaults/1/edit
  def edit
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    #
    @vault = Vault.first

  end

  # POST /vaults
  # POST /vaults.json
  def create
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"owner_name"=>"", "pincode"=>"", "pincode_confirm"=>"", "commit"=>"signin", "controller"=>"vaults", "action"=>"create"}
    # サインインまたはログインの審査と実行
    if params[:commit] == "signin"
      # vaultがなければ、サインインボタンが押される
      if params[:owner_name].present?
        # オーナー名が入力されていて
        if params[:pincode].present? && (params[:pincode] == params[:pincode_confirm])
          # PINCODEが一致していれば、
          @vault = Vault.new
          # オーナー名、PINCODE、ジャンル
          @vault.owner_name = params[:owner_name]
          @vault.pincode = params[:pincode]
          @vault.genres = params[:genres]
          # 利用開始日時と
          @vault.start_date = Time.now
          # 最終ログイン日をセットして
          @vault.recently_use_date = Time.now
          # vault作成
          if @vault.save
            # 成功したら、Ownerとしてログイン中に
            setOwner()
            # ルートへ
            redirect_to root_path, notice: 'サインインしてログイン中です'
            return
          else
            # 失敗したら、念のためOwnerを削除(ログアウト中に)
            resetOwner()
            @ownerName = params[:owner_name]
            flash[:alert] = "やり直してください!"
            render :action => 'new'
            return
          end
        else
          # PINCODEが不一致なら
          # 念のためOnwerを削除(ログアウト中に)
          resetOwner()
          @ownerName = params[:owner_name]
          flash[:alert] = showLabel("pincode") + "の入力がないか、または確認用と一致しません!"
          render :action => 'new'
          return
        end
      else
        # オーナー名が空なら
        # 念のためOnwerを削除(ログアウト中に)
        resetOwner()
        flash[:alert] = showLabel("owner_name") + "が空です!"
        render :action => 'new'
        return
      end
    elsif params[:commit] == "login"
      # すでにvaultがあれば、ログインボタンが押される
      @vault = Vault.first
      if @vault.pincode == params[:pincode]
        # PINCODEが一致していれば
        # 最終ログイン日をセットして
        @vault.recently_use_date = Time.now
        # Vaultを更新する
        @vault.save!
        setOwner()
        # ルートへ
        redirect_to root_path, notice: 'ログインしました'
        return
      else
        # 念のためログアウト中に
        resetOwner()
        flash[:alert] = showLabel("pincode") + "が違います!"
        render :action => 'new'
        return
      end
    elsif params[:commit] == "invade"
      # 強制ログイン
      # 名前が一致するUserがあれば
      user = User.where(:name => params[:user_name]).first
      if user.present?
        # 存在するなら、オーナーをリセットして
        resetOwner()
        # user_idをセッションamIfamiliarに入れて
        session[:amIfamiliar] = user.id
        # ルートへ
        redirect_to root_path, alert: "ユーザに切り替わりました"
        return
      else
        redirect_to root_path, alert: '失敗しました'
        return
      end
    else
      redirect_to root_path, alert: '失敗しました'
      return
    end
  end

  # PATCH/PUT /vaults/1
  # PATCH/PUT /vaults/1.json
  def update
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"owner_name"=>"", "pincode"=>"1111", "pincode_confirm"=>"", "id"=>"0"}
    # 入力なかった項目は、変更しない
    # PINCODEに入力があったときはその変更なので、確認用の入力が必要
    ownerName = params[:owner_name]
    pincode = params[:pincode]
    pincodeConfirm = params[:pincode_confirm]
    genres = params[:genres]
    #
    changeName = false
    changePin = false
    changeGenres = false

    @vault = Vault.first
    if ownerName.present?
      # 名前に入力があれば、新しい名前をセット
      @vault.owner_name = ownerName
      changeName = true
    end
    if pincode.blank? && pincodeConfirm.blank?
    else
      if pincode.present? && pincodeConfirm.blank?
        # PINCODEと確認用PINCODEの入力が揃っていないときは
        # 変更画面へ
        flash[:alert] = "確認用の" + showLabel("pincode") + "も必要です!"
        render :action => 'edit'
        return
      elsif pincode.blank? && pincodeConfirm.present?
        # PINCODEと確認用PINCODEの入力が揃っていないときは
        # 変更画面へ
        flash[:alert] = showLabel("pincode") + "も入力してください!"
        render :action => 'edit'
        return
      else
        if pincode != pincodeConfirm
          # PINCODEと確認用PINCODEが不一致なら
          # 変更画面へ
          flash[:alert] = showLabel("pincode") + "が確認用のものと一致しません!"
          render :action => 'edit'
          return
        else
          @vault.pincode = pincode
          changePin = true
        end
      end
    end
    if genres.present?
      # ジャンルは入力があれば、変更あり
      @vault.genres = genres
      changeGenres = true
    else
      # 入力なくて、元がありなら変更あり
      if @vault.genres.present?
        @vault.genres = genres
        changeGenres = true
      end
    end
    if  changeName == true || changePin == true || changeGenres == true
      if @vault.save!
        message = ""
        if changeName == true
          message += showLabel("owner_name") + "を変更しました "
        end
        if changePin == true
          message += showLabel("pincode") + "を変更しました"
        end
        if changeGenres == true
          message += showLabel("genres") + "を変更しました"
        end
        # ルートへ
        redirect_to root_path, notice: message
        return
      else
        # 変更画面へ
        flash[:alert] = "失敗しました!"
        render :action => 'edit'
        return
      end
    else
      # 何も入力がなかった
      # 変更画面へ
      flash[:alert] = "何も入力がありません!"
      render :action => 'edit'
      return
    end
  end

  # DELETE /vaults/1
  # DELETE /vaults/1.json
  def destroy
    # オーナー権を手放す(Vault=元祖オーナーの椅子を消す)。
    # kind=OWNERのファミリアが他に誰もいなければ、全員の管理権限が
    # 失われてしまうので手放せない(「最後の一人」ガード)
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)
    if noOwnersWouldRemain?(excludeVault: true)
      redirect_to root_path, :alert => "あなたが最後のオーナーです。先に誰かをオーナーに任命してから手放してください"
      return
    end
    vault = Vault.first
    vault.destroy if vault.present?
    resetOwner()
    resetFamiliar()
    respond_to do |format|
      format.html { redirect_to root_path, notice: 'オーナー権を手放しました' }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_vault
      @vault = Vault.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def vault_params
      params.require(:vault).permit(:owner_name, :pincode, :genres)
    end

    # vaults/new.html.erbはオーナー用フォームと一緒にファミリア用フォーム
    # (users/_familiarForm)も描画するので、どちらの経由でも@user/@userListを
    # 用意しておく
    def prepareFamiliarForm
      @user = User.new
      @userList = User.buildUserList
    end
end
