class UsersController < ApplicationController
  before_action :set_user, only: [:show, :edit, :update, :destroy]
  # 以前はedit/update/destroyに認可チェックが無く、誰でも直接URLを叩いて
  # 他人のkind(OWNERかどうか)やpincodeを書き換えられてしまっていた
  before_action :check_areYouOwner, only: [:index, :edit, :update, :destroy]


  # GET /users
  # GET /users.json
  def index
    @users = User.all.order(recently_use_date: "DESC")
    render :layout => "layouts/listLayout"     
  end

  # GET /users/1
  # GET /users/1.json
  def show
  end

  # GET /users/1/edit
  def edit
  end

  # POST /users
  # POST /users.json
  def create
    dbgTitle(controller_name, action_name, "enter")    
    dbgLog("params", params)
    # params:= {"user"=>
    #             {"name"=>"ようじ", "kind"=>"FAMILIAR", "pincode"=>"", "recently_use_date"=>"2020-11-04 13:50:38 +0900"},
    #         "commit"=>"書き込む", "work_id"=>"3"}
    # ログインフォーム(既存ユーザー)と新規登録フォームが別フォームに
    # 分かれたので、params[:user]はnewのときしか来ない
    workId = params[:work_id].to_i
    userId = params[:user_id]
    if userId.present?
      # すでに登録済みの人が、本人のpincodeで再ログインする
      # (以前はpincodeのチェックがポーズで、名前を選ぶだけで誰にでも
      # なりすませてしまっていた)
      @user = User.find(userId.to_i)
      if @user.pincode != params[:try_pincode]
        # 統合ログインページ(/login)へ戻す。以前はnew_user_path(単独の
        # 「ありがとうございます」ページ)に飛ばしていて、ログイン画面の
        # つもりが違う見出しのページに迷い込む形になっていた
        redirect_to login_path(:workId => workId), :alert => showLabel("pincode") + "が違います!"
        return
      end
      @user.recently_use_date = Time.now
    else
      #新規なら(名前とpincodeも必須。空のままだと後で誰にでも
      # なりすまされてしまうため)
      if params[:user][:name].blank? || params[:user][:pincode].blank?
        # どれかが空なら、work_idがあればWork#show(:id)、無ければroot
        redirect_to(workId > 0 ? work_path(:id => workId) : root_path, :alert => "入力は必須です。残念ですが、また今度!")
        return
      end
      @user = User.new(user_params)
    end
    if @user.save
      # 書き込めたら、user_idをセッションamIfamiliarに入れて
      session[:amIfamiliar] = @user.id
      if workId > 0
        # どの作品から来たかが分かっていれば、Appreciation#new(:work_id)へ
        redirect_to new_appreciation_path(:work_id => workId), :notice => "ありがとうございます"
      else
        # 統合ログインページ経由なら、root_pathへ
        redirect_to root_path, :notice => "ログインしました"
      end
      return
    else
      redirect_to(workId > 0 ? work_path(:id => workId) : root_path, :alert => "失敗しました!")
      return
    end
  end

  # PATCH /users/demote_self
  def demote_self
    # kind=OWNERのファミリアが、自分でオーナー権を手放す(ログアウトはしない)
    unless amIfamiliar?
      redirect_to root_path, :alert => SORRY_VISITOR
      return
    end
    user = User.find(session[:amIfamiliar])
    unless user.kind == Userkind::OWNER
      redirect_to root_path, :alert => "オーナーではありません"
      return
    end
    if noOwnersWouldRemain?(excludeUserId: user.id)
      redirect_to root_path, :alert => "あなたが最後のオーナーです。先に誰かをオーナーに任命してから手放してください"
      return
    end
    user.update(:kind => Userkind::FAMILIAR)
    redirect_to root_path, :notice => "オーナー権を手放しました"
  end

  # PATCH/PUT /users/1
  # PATCH/PUT /users/1.json
  def update
    # OWNERから降格させようとしていて、他にオーナーが誰も残らないなら拒否
    if @user.kind == Userkind::OWNER && user_params[:kind].present? && user_params[:kind] != Userkind::OWNER
      if noOwnersWouldRemain?(excludeUserId: @user.id)
        redirect_to edit_user_path(@user), :alert => "あなたが最後のオーナーです。先に別の人をオーナーに任命してから降格してください"
        return
      end
    end
    respond_to do |format|
      if @user.update(user_params)
        format.html { redirect_to @user, notice: 'ユーザー情報を変更しました' }
        format.json { render :show, status: :ok, location: @user }
      else
        format.html { render :edit }
        format.json { render json: @user.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /users/1
  # DELETE /users/1.json
  def destroy
    # OWNERを削除しようとしていて、他にオーナーが誰も残らないなら拒否
    if @user.kind == Userkind::OWNER && noOwnersWouldRemain?(excludeUserId: @user.id)
      redirect_to users_path, :alert => "あなたが最後のオーナーです。先に別の人をオーナーに任命してから削除してください"
      return
    end
    @user.destroy
    respond_to do |format|
      format.html { redirect_to users_url, notice: 'ユーザーを削除しました' }
      format.json { head :no_content }
    end
  end

  private
    # Use callbacks to share common setup or constraints between actions.
    def set_user
      @user = User.find(params[:id])
    end

    # Only allow a list of trusted parameters through.
    def user_params
      params.require(:user).permit(:kind, :name, :pincode, :recently_use_date)
    end
end
