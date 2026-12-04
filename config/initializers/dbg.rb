# 個人用デバッグ出力ヘルパー。puts自体がKernelメソッドであるのと同じ流儀で、
# controller/model/helperのどこからでもinclude不要・同じ書き方で呼べるようにしてある。
# Rails.logger.debug経由なので、config.log_levelをdebugより上げれば自動的に黙る
# (今のところdevelopment/production問わずdebugのままにしている)。
module Kernel
  private

  def dbgTitle(controllerName, actionName, comment)
    Rails.logger.debug("#---- #{controllerName}##{actionName} :#{comment} ---------")
  end

  def dbgLog(title, value)
    shown =
      if value.nil?
        "nil"
      elsif value == ""
        "''"
      else
        value.to_s
      end
    Rails.logger.debug("#----- #{title}:= #{shown}")
  end
end
