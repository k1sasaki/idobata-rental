# 特別

TheTitle = "MovieClipper"
AboutMessage = TheTitle + "\nムービー・クリッパー\nver2.15\nby 佐々木IT粗物店"
REFLET = "リフレット*"

# Participant's Roleは config/initializers/role.rb の Role モジュールに移動

# ThatDay's certainly
YEAR_ONLY = "YEAR_ONLY"
YEAR_MONTH = "YEAR_MONTH"
MONTH_DAY = "MONTH_DAY"
EXACTLY = "EXACTLY" 
GENERATION = "GENERATION"
ERROR = "ERROR"
UNSET = "UNSET"

# ThatDay's use(RELEASE_DAY/J_RELEASE_DAY/BIRTH_DAY/DEATH_DAY/BASED_DAY/SAW_DAY/REKORDED_DAY/BOUGHT_DAY)は config/initializers/useday.rb の Useday モジュールに移動

# 西暦年の範囲
AD_MINI  = 1900
AD_MAX  = 2100
# 標準的な起点年
PRIME_ISSUE_DATE = 2000

# 鑑賞手段(THEATER/BROADCAST/ON_DEMAND/RENTAL/SELLVIDEO)は config/initializers/means.rb の Means モジュールに移動(RECORDEDも同モジュール内)

# 粋なセリフのセパレータ
SEPARATOR_SENTENCE = "#"
SEPARATOR_CONTEXT = "@"
SEPARATOR_WORK_AKA = "$"


# 評価(LOVE/LIKE/NOT_BAD/DISLIKE)は config/initializers/eval.rb の Eval モジュールに移動

# 言語(JA/EN/FR/IT/ZH/KO/BOTH/OTHER)は config/initializers/lang.rb の Lang モジュールに移動

# 状態(HIGH/NORMAL/BAD)は config/initializers/condition.rb の Condition モジュールに移動

# 販売(CELLED/RECORDED)は config/initializers/medium_kind.rb の MediumKind モジュールに移動

# メディアタイプ(DOWNLOAD/BR/DVD/VHS)は config/initializers/medium_type.rb の MediumType モジュールに移動

# ビジターへのメッセージ
SORRY_VISITOR = "すみません。その操作はオーナーにしか許されていません"
SORRY_NOT_FAMILIAR = "すみません。まだ、おなじみさんではないようです"

# ユーザ種別(VISITOR/OWNER/FAMILIAR)は config/initializers/userkind.rb の Userkind モジュールに移動

# 推奨選択肢は config/initializers/recommend.rb の Recommend モジュールに移動

# 改ページ行数
LINE_LIMIT10 = 10
LINE_LIMIT20 = 20

# 表示文字数
LIMIT_ACTORS_LIST_LENGTH = 200

# 画面項目幅
ORDER_NUMBER_WIDTH = 3

