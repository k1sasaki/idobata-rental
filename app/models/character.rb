class Character < ApplicationRecord

  # ブラウザからの取込みで先頭/末尾に半角スペースが紛れ込むことがあるので保存時に取り除く
  before_validation :stripTempPartName
  def stripTempPartName
    self.temp_part_name = temp_part_name.strip if temp_part_name.present?
  end

  def isOtherRefered(currentCastingId)
    # 引数のキャスティング(自分自身)を除いて、このCharacterを参照しているCastingがあるか
    otherCasting = Casting.where(:character_id => self.id).where.not(:id => currentCastingId)
    if otherCasting.present?
      return true # ある
    else
      return false # ない
    end
  end

  # nifty_words用
  def getNiftyWordList() # このキャラクタの粋なセリフを全件、ハッシュの配列として取り出す
    sentenceArray = Array.new 
    self.nifty_words.split(SEPARATOR_SENTENCE).each do |sentence| # #で分割
      if sentence.present? # 先頭が#のときの仕様があいまいなのだが、先頭の#は無視
        workName = ""
        context = ""
        word = ""
        sentenceHash = Hash.new
        if sentence.present?
          # [#]word@context$workName
          aLine = sentence.split(SEPARATOR_WORK_AKA) # $で分割
          workName = aLine[1] if aLine[1].present?
          term = aLine[0].split(SEPARATOR_CONTEXT) # @で分割
          context = term[1] if term[1].present?
          word = term[0]
        end
        sentenceHash[:work_name] = workName
        sentenceHash[:context] = context
        sentenceHash[:word] = word
        sentenceArray.push(sentenceHash)
      end
    end
    return sentenceArray
  end

  def pushNiftyWord(sentenceHash) # このキャラクタの粋なセリフの末尾に、指定されたもの(ハッシュ)を追加する
    workName = sentenceHash[:work_name] || ""
    context = sentenceHash[:context] || ""
    word = sentenceHash[:word] || ""

    # [#]word@context$workName
    if !self.nifty_words.present? # 新規なら初期化しておき
      self.nifty_words = ""
    end
    self.nifty_words += 
      SEPARATOR_SENTENCE +
      word +
      SEPARATOR_CONTEXT +
      context +
      SEPARATOR_WORK_AKA +
      workName

    self.save
  end

  def deleteAtNiftyWord(displacement) # このキャラクタの粋なセリフから指定された位置(0オリジン)のものを削除する
    sentenceArray = self.getNiftyWordList()
    sentenceArray.delete_at(displacement)
    self.replaceNiftyWords(sentenceArray)
  end

  def replaceNiftyWords(sentenceArray) # このキャラクタの粋なセリフを引数のハッシュの配列で置き換える
    niftyWords = ""
    sentenceSeparator = "" # 先頭に#は前置させない。次から入れる
    # [#]word@context$workName
    sentenceArray.each do |sentence| # 配列全件分について、ハッシュから組み立てながら
      if sentence[:word].present?
        niftyWords += 
          sentenceSeparator +
          sentence[:word] +
          SEPARATOR_CONTEXT +
          sentence[:context] +
          SEPARATOR_WORK_AKA +
          sentence[:work_name]
        sentenceSeparator = SEPARATOR_SENTENCE
        end
    end
    # そのキャラクタの粋なセリフを上書きして
    self.nifty_words = niftyWords
    # 保存
    self.save
  end

  def getNiftyWord(displacement) # このキャラクタの指定されたセリフだけを取り出しハッシュのまま返す
    sentenceArray = self.getNiftyWordList()
    return sentenceArray[displacement]

  end

  def replaceNiftyWordAt(displacement, sentenceHash) # このキャラクタの指定されたセリフだけを上書きする
    sentenceArray = self.getNiftyWordList()
    sentenceArray[displacement] = sentenceHash
    self.replaceNiftyWords(sentenceArray)
  end

  def getWorkInfos() # このキャラクタを指すキャスティングが持っている作品の、作品名とidのハッシュで返す
    workInfo = Hash.new
    Casting.where(:character_id => self.id).each do |casting|
      name = Work.find(casting.work_id).concateName()
      workInfo[name] = casting.work_id
    end
    return workInfo
  end


  # クラスメソッド -------------------------------------------------------------------

  def self.buildId2Name()
    result = Hash.new
    Character.order(id: "ASC").each do |character|
      result[character.id] = character.temp_part_name
    end
    return result
  end


end
