class CreditsController < ApplicationController
  before_action :check_areYouOwner, only: [:add, :register, :destroy]

  # GET    /credits/:credit_id/add(.:format)
  def add
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)
    @work = Work.find(params[:work_id].to_i)
    # 参加者プルダウン(五十音順)
    @participantList = Participant.orderByYomiForPulldown
    # この作品に既に登録済みのスタッフ
    @credits = Credit.where(:work_id => @work.id)
  end

  # POST   /credits/:credit_id/register(.:format)
  def register
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)
    workId = params[:work_id].to_i
    participantId = params[:participant_id].to_i
    role = params[:role]
    if participantId.blank? || participantId == 0
      redirect_to work_path(:id => workId), alert: '人物を選択してください!!'
      return
    end
    credit = Credit.new(:work_id => workId, :participant_id => participantId, :role => role)
    credit.save!
    redirect_to work_path(:id => workId), notice: 'スタッフを追加しました'
  end

  # DELETE /credits/1
  def destroy
    dbgTitle(controller_name, action_name, "enter")
    dbgLog("params", params)
    credit = Credit.find(params[:id])
    workId = credit.work_id
    credit.destroy!
    redirect_to work_path(:id => workId), notice: 'スタッフを取消しました'
  end
end
