class Rekord < ApplicationRecord

  belongs_to :work, optional: true, touch: true

  def self.buildId2RekordedDay()
    result = Hash.new
    Rekord.order(id: "ASC").each do |rekord|
      if rekord.rekorded_day_id.present? && rekord.rekorded_day_id != 0
        result[rekord.id] = Thatday.find(rekord.rekorded_day_id).getThatday()
      else
        # ないときは、更新日を(移行処置)
        result[rekord.id] = rekord.updated_at.strftime("%Y-%m-%d")
      end
    end
    return result
  end

  def self.buildId2MediumName()
    query = "SELECT 
              rekords.id, temp_medium_name, 
              media.identity_name AS identity_name
            FROM rekords 
            LEFT JOIN media ON rekords.medium_id = media.id  
            " 
    rekordMediaNames = Rekord.find_by_sql(query)

    result = Hash.new
    rekordMediaNames.each do |term|
      if term.temp_medium_name.present?
        result[term.id] = "仮:" + term.temp_medium_name.to_s
      else
        result[term.id] = term.identity_name
      end
    end
    return result
  end


  def self.buildWorkId2RekordId()
    result = Hash.new
    Rekord.order(id: "ASC").each do |rekord| # 最新が残る
        result[rekord.work_id] = rekord.id
    end
    return result
  end

  def self.buildWorkId2MediumNameOld()
    result = Hash.new
    Rekord.order(id: "ASC").each do |rekord| # 最新が残る
      if rekord.medium_id.present?
        result[rekord.work_id] = Medium.find(rekord.medium_id).identity_name
      else
        result[rekord.work_id] = rekord.temp_medium_name        
      end
    end
    return result
  end

  def self.buildWorkId2MediumName()
    result = Hash.new
    query = "SELECT
            works.id AS id, rekords.temp_medium_name, media.identity_name
              FROM rekords
              INNER JOIN works ON works.id = rekords.work_id
              LEFT JOIN media ON rekords.medium_id = media.id 
              ORDER BY works.id
            " 
    rekordedMedia = Rekord.find_by_sql(query)

    # puts(rekordedMedia.inspect())
    # puts(rekordedMedia.size.to_s + "件")

    rekordedMedia.each do |term|
      if term.temp_medium_name.present?
        if result[term.id].blank?
          result[term.id] = term.temp_medium_name
        else
          result[term.id] = result[term.id] + "."
        end
      else
        if result[term.id].blank?
          result[term.id] = term.identity_name
        else
          result[term.id] = result[term.id] + "."
        end
      end
    end

    # puts(result.inspect())
    # puts(result.size.to_s + "件")

    return result
  end


end
