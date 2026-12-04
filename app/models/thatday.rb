class Thatday < ApplicationRecord
	# Thatdayはたくさんのオブジェクトから参照されているが、それはhas_manyではなく以下の限定的な従属関係にある
	# Workにあるrelease_date_idはworkとして参照される。作品の公開日
	has_one :work, foreign_key: :release_date_id
	# Participantにあるbirth_day_idはborn_participantとして参照される。人物の誕生日
	has_one :born_participant, class_name: "Participant", foreign_key: :birth_day_id
	# Participantにあるdeath_day_idはdied_participantとして参照される。人物の命日
	has_one :died_participant, class_name: "Participant", foreign_key: :death_day_id
	# Appreciationにあるsaw_day_idはappreciationとして参照される。鑑賞日
	has_one :appreciation, foreign_key: :saw_day_id
	# Rekordにあるrekorded_day_idはrekordとして参照される。録画日
	has_one :rekord, foreign_key: :rekorded_day_id
	# Mediaにあるbought_day_idはmediumとして参照される。購入日
	has_one :medium, foreign_key: :bought_day_id
	# これでParticipant.where(:birth_day_id => thatday.id).firstなどと書かずにこう書けるthatday.born_participant

  def setThatday(year, month, day)
    resultCheckYear = checkYear(year)
    resultCheckMonth = checkMonth(month)
    resultCheckDay = checkDay(day)
    if resultCheckYear == false
      return ERROR
    end
    if resultCheckMonth == false
      return ERROR
    end
    if resultCheckDay == false
      return ERROR
    end
    # 組み合わせ y m d
    if resultCheckYear == nil
      if resultCheckMonth == nil
        if resultCheckDay == nil
          # - - -
          self.year = nil
          self.month = nil
          self.day = nil
          self.certainly = UNSET
          self.exact_day = nil
          return UNSET
        else
          # - - ?
          return ERROR
        end
      elsif resultCheckDay == nil
        # - m -
        return ERROR
      else
        # - m d
        self.year = nil
        self.month = month.to_i
        self.day = day.to_i
        self.certainly = MONTH_DAY
        self.exact_day = nil
      end
    else
      # y ? ?
      if resultCheckMonth == nil
        # y - ?
        if resultCheckDay == nil
          # y - -
          self.year = year.to_i
          self.month = nil
          self.day = nil
          self.certainly = YEAR_ONLY
          self.exact_day = nil
        else
          # x - d
          return ERROR
        end
      else
        # y m ?
        if resultCheckDay == nil
          # y m -
          self.year = year.to_i
          self.month = month.to_i
          self.day = nil
          self.certainly = YEAR_MONTH
          self.exact_day = nil
        else
          # y m d
          begin
            self.year = year.to_i
            self.month = month.to_i
            self.day = day.to_i
            self.exact_day = Date.new(self.year, self.month, self.day)
            self.certainly = EXACTLY
          rescue
            return ERROR           
          end
        end
      end
    end
    self.save!
    return self.certainly
  end

  def setExactly(ymd)
    self.exact_day = ymd
    self.year = ymd.year
    self.month = ymd.month
    self.day = ymd.day
    self.certainly = EXACTLY
    self.save!
    return EXACTLY
  end

  def setYearsAgo(years, basedDay)
    self.years_ago = years
    self.based_day_id = basedDay.id
    #
    bDay = Thatday.find(based_day_id)
    basedDay.getExactlyDate()
    bYear = bDay.year        
    bMonth = bDay.month        
    baseYvalue = getYearValue(bYear, bMonth)
    # その年は = 基準年 - year年前
    self.year = (baseYvalue - years).round.to_i
    self.certainly = YEAR_ONLY
    self.save!
    return YEAR_ONLY
  end

  def setPeriod(gen)
    if checkGeneration(gen) == true
      self.generation = gen.to_i
      self.certainly = GENERATION
      self.save!
      return GENERATION
    end
    return ERROR
  end

  def setUse(use)
    self.use = use
    self.save!
  end

  def initAndSave(use)
    self.certainly = UNSET 
    self.use = use
    self.year = nil 
    self.month = nil 
    self.day = nil 
    self.save!
  end

  def voidBasedday()
    # 基準日があれば無効にする。主に自身が削除される前の手続き
    if self.based_day_id.present?
      basedday = Thatday.find(self.based_day_id)
      basedday.destroy
      self.based_day_id = nil
      self.save!
    end
  end


#------------------------
  def getCertainly()
    return self.certainly
  end

  def isUnset()
    return self.getCertainly == UNSET
  end

  def getExactlyDate()
    if self.certainly == EXACTLY    
      return self.exact_day
    else
      return nil
    end
  end

  def getThatday()
    # YEAR_ONLY   y - - -
    # YEAR_MONTH  y m - -
    # MONTH_DAY   - m d -
    # EXACTLY     y m d -
    # GENERATION  - - - g
    if self.generation.present?
      return self.generation.to_s + "年代"
    else
      case self.certainly
      when YEAR_ONLY then
        return self.year.to_s
      when YEAR_MONTH then
        return self.year.to_s + "." + self.month.to_s
      when MONTH_DAY then
        return self.month.to_s + "/" + self.day.to_s
      when EXACTLY then
        return self.year.to_s + "." + self.month.to_s + "." + self.day.to_s
      when GENERATION then
        return self.generation.to_s + "年代"
      else
        #return "????"
        return ""
      end
    end
  end

  def getThatdayDegit()
    # YEAR_ONLY   y - - -
    # YEAR_MONTH  y m - -
    # MONTH_DAY   - m d -
    # EXACTLY     y m d -
    # GENERATION  - - - g
    case self.certainly
    when YEAR_ONLY then
      return self.year.to_s + "0000"
    when YEAR_MONTH then
      return self.year.to_s + self.month.to_s.rjust(2, '0') + "00"
    when MONTH_DAY then
      return "9999" + self.month.to_s.rjust(2, '0') + self.day.to_s.rjust(2, '0')
    when EXACTLY then
      return self.year.to_s + self.month.to_s.rjust(2, '0') + self.day.to_s.rjust(2, '0')
    when GENERATION then
      return self.generation.to_s + "0000"
    else
      #return "????"
      return "????????"
    end
  end

  def getYearsAgo()
    nowaday = Date.today
    todayYear = nowaday.year
    todayMonth = nowaday.month
    todayYvalue = getYearValue(todayYear, todayMonth)
    # 
    if self.certainly == "GENERATION"
      return ((todayYvalue - (self.generation + 0)).round.to_i.to_s + "年前")
    else
      thisYear = self.year
      if self.month.blank?
        thisMonth = 6
      else
        thisMonth = self.month
      end
      thisYvalue = getYearValue(thisYear, thisMonth)
      return ((todayYvalue - thisYvalue).round.to_i.to_s + "年前")
    end
  end

	# icludes後、先読みが残っているときに使う
	def getPreloadedReferedRecord()
		work || born_participant || died_participant || appreciation || rekord || medium
	end

  # def getReferedRecord()
  #   case self.use
  #   when Useday::RELEASE_DAY
  #     Work.where(:release_date_id => self.id).first
  #   when Useday::J_RELEASE_DAY
  #     Work.where(:release_date_id => self.id).first
  #   when Useday::BIRTH_DAY
  #     Participant.where(:birth_day_id => self.id).first
  #   when Useday::DEATH_DAY
  #     Participant.where(:death_day_id => self.id).first
  #   when Useday::BASED_DAY
  #     Thatday.where(:based_day_id => self.id).first
  #   when Useday::SAW_DAY
  #     Appreciation.where(:saw_day_id => self.id).first
  #   when Useday::REKORDED_DAY
  #     Rekord.where(:rekorded_day_id => self.id).first
  #   when Useday::BOUGHT_DAY
  #     Medium.where(:bought_day_id => self.id).first
  #   else
  #     nil
  #   end
  # end


  def getAge()
    # この日を誕生日として今日までの経過年月日値を求める
    thisNumberOfTheDays = self.getNumberOfTheDays()
    todayNumberOfTheDays = calcNumberOfTheDays(Date.today)
    return getFullAge(todayNumberOfTheDays, thisNumberOfTheDays)    
  end

  def getDeathAge(deathDayId)
    # この日を誕生日として引数の没年月日までの経過年月日値を求める
    birthNumberOfTheDays = self.getNumberOfTheDays()
    deathThatday = Thatday.find(deathDayId)
    deathNumberOfTheDays = deathThatday.getNumberOfTheDays()
    return getFullAge(deathNumberOfTheDays, birthNumberOfTheDays)
  end



  def getNumberOfTheDays()
    case self.certainly
    when YEAR_ONLY then
      return self.year * 10000 + 6 * 100 + 30 # その年の6月30日までの通算日
    when YEAR_MONTH then
      return self.year * 10000 + self.month * 100 + 15 # その年月の15日までの通算日
    when EXACTLY then
      return self.year * 10000 + self.month * 100 + + self.day # その年月日の通算日
    else
      return nil
    end

  end

  #------------------------

  def self.ad2japanYear(year)
    if year >= 2019
      return "R" + check1(year - 2019 + 1).to_s
    elsif year >= 1989
      return "H" + check1(year - 1989 + 1).to_s
    elsif year >= 1926
      return "S" + check1(year - 1926 + 1).to_s
    elsif year >= 1912
      return "T" + check1(year - 1912 + 1).to_s
    elsif year >= 1868
      return "M" + check1(year - 1868 + 1).to_s
    end
  end





  #------------------------
  private

    def calcNumberOfTheDays(dateObject)
      return dateObject.year * 10000 + dateObject.month * 100 + dateObject.day 
    end

    def getFullAge(toNumberOfTheDays, fromNumberOfTheDays)

      dbgLog("to日付", toNumberOfTheDays)
      dbgLog("from日付", fromNumberOfTheDays)

      return (toNumberOfTheDays - fromNumberOfTheDays) / 10000
    end

    def checkYear(y)
      if y.blank?
        return nil
      end
      if y.to_i < AD_MINI || y.to_i > AD_MAX
        return false
      else
        return true
      end 
    end

    def checkGeneration(gen)
      if gen.to_i < AD_MINI || gen.to_i > AD_MAX
        return false
      end
      if gen.to_i.modulo(10) > 0
        return false
      end
      return true
    end

    def checkMonth(m)
      if m.blank?
        return nil
      end
      if m.to_i < 1 || m.to_i > 12
        return false
      else
        return true
      end 
    end

    def checkDay(d)
      if d.blank?
        return nil
      end
      if d.to_i < 1 || d.to_i > 31
        return false
      else
        return true
      end 
    end

    def getYearValue(year, month)
      return (year.to_f + (month/12).to_f)
    end

    def self.check1(year)
      if year == 1
        year = "元"
      end
      return year
    end

end
