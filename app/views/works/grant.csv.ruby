require 'csv'
require 'nkf'
csv_data = CSV.generate do |csv|
  csv << %w(項番(作品) 項番(出演) id 通称 副題 邦画 原題 識別 シリーズ ノート 媒体識別 出演者[役名])
  
  oldWorkId = nil
  work_nr = 0
  actor_nr =  0

  @works.each do |work|
    isJapanese = showBoolean(work.is_japanese)
    if work.series_name.present?
      seriesNameSerial = work.series_name + "#" + work.series_serial 
    else
      seriesNameSerial = ""
    end
    actorName = @actor2Aka[work.actor_id].to_s + work.temp_actor_name.to_s
    if @character2Name[work.character_id].present?
      actorName += "[" + @character2Name[work.character_id] + "]"
    end

    if oldWorkId != work.id
      work_nr += 1
      oldWorkId = work.id
      actor_nr = 0
    end
    if work.actor_id.present? || work.temp_actor_name.present?
      actor_nr += 1
    end

    csv << [

      work_nr,
      actor_nr,
      work.id,
      work.aka,
      work.sub_title,
      isJapanese,
      work.original_title,
      work.identifier,
      seriesNameSerial, 
      work.tags,
      @work2MediumName[work.id],
      actorName

    ]
  end
end

NKF::nkf('--sjis -Lw', csv_data)
