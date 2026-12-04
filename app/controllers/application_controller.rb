class ApplicationController < ActionController::Base
  include ApplicationHelper

  before_action :initFirst

  # dbgTitle/dbgLogはKernel拡張(config/initializers/dbg.rb)に移動

  def takeOutThatday(use, thatdayId)
    #dbgTitle(controller_name, action_name, "takeOutThatday")    
    #dbgLog("use", use)

    if thatdayId.present? && thatdayId > 0
    #  dbgLog("あり:thatdayId", thatdayId)
      theDay = Thatday.find(thatdayId)
    else
    #  dbgLog("なし:thatdayId", thatdayId)
      # ないときは表示用に組み立てるだけ(保存しない)。
      # GETで開くたびに保存すると、フォームを送信せず閉じただけで
      # 参照されない空のThatdayが溜まってしまうため。実際の保存は
      # フォーム送信時にresetDate側が(id空欄なら新規作成という
      # 既存のロジックで)行う。
      theDay = Thatday.new
      theDay.certainly = UNSET
      theDay.use = use
    end
    return theDay
  end

  def resetDate(use, formDay, thatDayId, params)
    # dbgTitle(controller_name, action_name, "resetDate")    
    # dbgLog("use", use)
    # (用途, フォーム上の日付プレフィクス, Thatdayのid, コントローラがもらっていたparams)  
    # 日付差し替え
    if thatDayId.present? && thatDayId > 0
    #  dbgLog("あり:thatdayId", thatDayId)
      thatDay = Thatday.find(thatDayId)
    else
    #  dbgLog("なし:thatdayId", thatDayId)
      # ないときは作って
      thatDay = Thatday.new
      thatDay.initAndSave(use)
    end
    if params[formDay + "_generation"].present?  
      # 年代優先
      thatDay.setPeriod(params[formDay + "_generation"])
      # 年代ならその年の1月1日に
      thatDay.setThatday(params[formDay + "_generation"], "01", "01")

    elsif params[formDay + "_year"].present? || params[formDay + "_month"].present? || params[formDay + "_day"].present?      
      # それから年月日指定に従う
      thatDay.setThatday(params[formDay + "_year"], params[formDay + "_month"], params[formDay + "_day"])
    end
    thatDay.setUse(use) # 念のため
    return thatDay.id
  end

  def fillLeadingZero(i, nod)
    return sprintf("%0" + nod.to_s + "d", i)
  end

  def check_areYouOwner
    if !amIowner?
      # 戻す
      redirect_back(fallback_location: root_path, :alert => SORRY_VISITOR)
      return
    end
  end

  def check_areYouFamiliar
    # 通常は作品ページの「観た」ボタン自体がamIowner?||amIfamiliar?の
    # ときしか出ないので、ここに来るのは直接URLを叩いた場合などの保険。
    # 統合ログインページ(/login)に、どの作品からだったかを引き継いで
    # 戻す
    if !amIowner? && !amIfamiliar?
      dbgTitle(controller_name, action_name, "enter")
      dbgLog("amIowner?", amIowner?)
      dbgLog("amIfamiliar?", amIfamiliar?)
      @work = Work.find(params[:work_id].to_i)
      redirect_to login_path(:workId => @work.id), :alert => SORRY_NOT_FAMILIAR
      return
    end
  end


  
  private
    # 「最後の一人」(Vaultも、kind=OWNERのUserも誰もいなくなる)を防ぐための
    # 判定。excludeVault: trueならVaultを消す前提で数えない。
    # excludeUserId: そのUser自身を降格/削除する前提でOWNERの数に入れない。
    def noOwnersWouldRemain?(excludeVault: false, excludeUserId: nil)
      vaultCount = excludeVault ? 0 : Vault.count
      ownerUserCount = User.where(:kind => Userkind::OWNER).where.not(:id => excludeUserId).count
      return (vaultCount + ownerUserCount) == 0
    end

    # params[:returnTo]は自サイト内の相対パスのときだけ使う(不正な外部URLへの
    # オープンリダイレクト防止)。それ以外・未指定はroot_pathへ。
    def safeReturnTo
      if params[:returnTo].present? && params[:returnTo].start_with?("/")
        return params[:returnTo]
      end
      return root_path
    end

    def initFirst()
      vault = Vault.first
      if vault.present?
        if vault.owner_name.present?
          session[:ownerName] = vault.owner_name
        else
          session[:ownerName] = "???"
        end
      else
        session[:ownerName] = ""
      end
      if session[:debugMode].blank? 
        session[:debugMode] = "_"
      end
    end
end
