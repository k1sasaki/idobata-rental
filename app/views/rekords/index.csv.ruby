require 'csv'
require 'nkf'
csv_data = CSV.generate do |csv|
  csv << %w(id 記録日 言語 字幕言語 再生時間 状態 記録密度 作品名 媒体識別 位置)
  @rekords.each do |rekord|
    rekordedDay = Thatday.find(rekord.rekorded_day_id).getThatday()
    language = Lang.label_for(rekord.language)
    superLanguage = Lang.label_for(rekord.super_language)
    playTime = showHourMin(rekord.play_time)
    condition = Condition.label_for(rekord.condition)
    density = Density.label_for(rekord.density)
    workAka = Work.find(rekord.work_id).aka
    if rekord.medium_id.present?
      identityName = Medium.find(rekord.medium_id).identity_name
    else
      identityName = rekord.temp_medium_name
    end
    csv << [
      rekord.id,
      rekordedDay,
      language,
      superLanguage,
      playTime,
      condition,
      density,
      workAka,
      identityName,
      rekord.position 
    ]
  end
end
NKF::nkf('--sjis -Lw', csv_data)


