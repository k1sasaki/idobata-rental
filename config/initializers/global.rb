class Global

  # Role2letter/Letter2role は config/initializers/role.rb の Role モジュールに移動

  Years = (AD_MINI.to_s..AD_MAX.to_s).to_a
  Months = ("1".."12").to_a
  Days = ("1".."31").to_a
  Gens = [
    AD_MINI,
    AD_MINI + 10,
    AD_MINI + 20,
    AD_MINI + 30,
    AD_MINI + 40,
    AD_MINI + 50,
    AD_MINI + 60,
    AD_MINI + 70,
    AD_MINI + 80,
    AD_MINI + 90,
    AD_MINI + 100,
    AD_MINI + 110,
    AD_MINI + 120,
    AD_MINI + 130,
    AD_MINI + 140,
    AD_MINI + 150,
    AD_MINI + 160,
    AD_MINI + 170,
    AD_MINI + 180,
    AD_MINI + 190,
    AD_MAX
  ]

  LinkMeanings = [
    "Wikipedia",
    "オフィシャル・サイト",
    "IMDb",
    "KINENOTE",
    "all cinema",
    "日本映画データベース",
    "映画.com",
    "YouTube",
    "サウンドトラック",
    REFLET
  ]

  # Means2letter/Letter2means は config/initializers/means.rb の Means モジュールに移動

  # Eval2letter/Letter2eval は config/initializers/eval.rb の Eval モジュールに移動

  # Lang2letter/Letter2lang は config/initializers/lang.rb の Lang モジュールに移動

  # Condition2letter/Letter2condition は config/initializers/condition.rb の Condition モジュールに移動

  # MediumKind2letter/Letter2mediumKind は config/initializers/medium_kind.rb の MediumKind モジュールに移動

  # MediumType2letter/Letter2mediumType は config/initializers/medium_type.rb の MediumType モジュールに移動

  # Userkind2letter は config/initializers/userkind.rb の Userkind モジュールに移動

  # 推奨選択肢は config/initializers/recommend.rb の Recommend モジュールに移動

  # タグ用
  GenreList = [
    "Action", 
    "Adult", 
    "Adventure", 
    "Animation",
    "Comedy", 
    "Crime", 
    "Documentary", 
    "Drama",
    "Fantasy", 
    "Horror", 
    "Historical", 
    "Investigation", 
    "Music", 
    "Mystery", 
    "Romance",
    "Sci-Fi", 
    "Thriller", 
    "TV",
    "War", 
    "Western", 
    "時代劇"
  ]

  # Useday2letter は config/initializers/useday.rb の Useday モジュールに移動

  

end