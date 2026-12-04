# 井戸端レンタル(idobata_rental)

信頼できる身内・友人の輪で、お互いの録画作品の蔵書を教え合い、貸し借りするためのアプリです。個人用の録画管理ツール「MovieClipper」の派生版で、1つのインスタンスを輪の全員で共有し、全員が全員の蔵書を見て、鑑賞記録を書き合える、という単純な仕組みになっています。

このREADMEは、**新しく1つのインスタンスを立ち上げる管理者向け**の手順書です。立ち上がったあとの使い方(作品や媒体の登録、鑑賞記録の書き方など)は、別紙の「録画管理手引き」を参照してください。

## 1. これは何か

- ログイン・ユーザー単位のデータ分離はありません。輪の全員が全員の分を見られる前提で、1インスタンス・1DBだけで足ります。
- 「オーナー」(管理者を兼ねる)と「ファミリア」(お名前とパスコードだけで登録できる一般メンバー)の2層構造です。
- 外部のAPIキーなどは一切使っていません(Rails標準のsecret_key_base以外に、秘密情報を必要とする機能はありません)。

## 2. 前提条件

- **Ruby 2.6.5**(`rbenv`などで用意してください。`.ruby-version`に固定されています)
- **Rails 5.2.8.1** / **Bundler 1.17.2**(Gemfile.lockに固定されています。新しいBundlerでは依存解決に失敗することがあるので、`gem install bundler -v 1.17.2`などで同じ版を用意してください)
- **PostgreSQL**(9.1以上。動作確認はPostgreSQL 16系で行っています)
- **Node.js**(CoffeeScript・JavaScriptの圧縮処理に必要です。JS実行環境をgemで同梱していない構成なので、別途インストールしてください。無いと`assets:precompile`でエラーになります)
- Webサーバーは**Puma**(Gemfileに同梱、追加インストール不要)
- 公開するなら、リバースプロキシ側でHTTPS化されていること(後述)

古いバージョン前提であることについては、6章を参照してください。

## 3. 導入手順

このアプリは**production(本番)モードで動かす**前提です。developmentモードのまま外部に公開すると、詳細なエラー画面やRailsの開発用機能がそのまま外部から見えてしまう恐れがあるためです。

1. リポジトリを取得します。
    ```
    git clone <このリポジトリのURL> idobata_rental
    cd idobata_rental
    ```
2. Gemを導入します。
    ```
    bundle install
    ```
3. `config/database.yml`の`production`(必要なら`development`/`test`も)の`database:`名を、このインスタンス用の名前に書き換えます(他のインスタンスと重複しない名前であれば構いません)。
4. master.keyを**新規に**生成します。他のインスタンスのmaster.keyを使い回さないでください(secret_key_baseが共有されてしまいます)。

    `config/credentials.yml.enc`はGitにそのまま入っている(クローンしてきた元のインスタンスの鍵で暗号化されたもの)ので、**先に削除してから**実行してください。削除せずに実行すると、鍵が無いのに既存の暗号化ファイルを復号しようとして、`ActiveSupport::MessageEncryptor`のエラーで落ちます。
    ```
    rm config/credentials.yml.enc
    EDITOR="vim" bin/rails credentials:edit
    ```
    エディタが開いて保存すると、`config/master.key`と`config/credentials.yml.enc`が新規に作られます。この2つのファイルは外部に公開しないでください(`master.key`は`.gitignore`済みです)。
5. データベースを作成します。
    ```
    RAILS_ENV=production bundle exec rails db:create db:schema:load
    ```
    空の状態で立ち上がります(作品・媒体・ユーザーとも0件)。development/testも使いたい場合は、同じコマンドを`RAILS_ENV=development`/`RAILS_ENV=test`でも実行してください。
6. アセットをプリコンパイルします。
    ```
    RAILS_ENV=production bundle exec rails assets:precompile
    ```
    ここでエラーが出る場合、多くはNode.jsが見つからないことが原因です(2章参照)。

## 4. 起動・停止

`start.sh`/`stop.sh`の例を挙げます。ポート番号(以下は3111)は、他のインスタンスと重複しないよう割り当ててください。

`start.sh`:
```bash
#!/bin/bash
cd ~/projects/idobata_rental
if pgrep -f "rails s -e production -b 0.0.0.0 -p 3111" > /dev/null; then
    echo "idobata_rental is already running."
    exit 0
fi
echo "Starting idobata_rental in background..."
setsid nohup bash -c '
    export PATH="$HOME/.rbenv/bin:$PATH"
    eval "$(rbenv init -)"
    cd ~/projects/idobata_rental
    RAILS_SERVE_STATIC_FILES=true bundle exec rails s -e production -b 0.0.0.0 -p 3111
' > /dev/null 2>&1 &
```

- `RAILS_SERVE_STATIC_FILES=true`を付けているのは、別途nginxなどを用意していない前提で、Puma自身にプリコンパイル済みのアセットを配らせるためです。
- `config/environments/production.rb`で`config.force_ssl = true`になっています。リバースプロキシがHTTPSで終端し、`X-Forwarded-Proto: https`ヘッダーを正しく付けてくれる構成であれば問題なく動きます。この構成が無い(HTTPS化していない)場合は、`force_ssl`をfalseに変更する必要があります。

`stop.sh`:
```bash
#!/bin/bash
APP_NAME="idobata_rental"
PORT=3111
PID=$(lsof -t -i :$PORT)
if [ -z "$PID" ]; then
  echo "=== $APP_NAME is not running ==="
  exit 0
fi
echo "=== Stopping $APP_NAME (PID: $PID) ==="
kill "$PID"
sleep 1
if ps -p "$PID" > /dev/null; then
  kill -9 "$PID"
fi
echo "=== $APP_NAME stopped ==="
```

起動後、`curl http://localhost:3111/`で確認できます(`force_ssl`が有効だとHTTPSへのリダイレクト応答が返ります。それ自体は正常です)。

## 5. 初めての利用

ブラウザで開くと、「まだ誰もサインインしていません。最初のオーナーとしてサインインします。」と画面が自動的に案内します。お名前とパスコードを決めてサインインすれば、それだけで最初のオーナーになれます。それ以降の使い方(作品・媒体の登録、鑑賞記録の書き方など)は「録画管理手引き」を参照してください。

## 6. (今後の課題)配置先ごとの注意

- このアプリはRuby 2.6.5・Rails 5.2.8.1という、どちらも保守期限(EOL)を過ぎたバージョンの組み合わせを前提にしています。身内だけで使う分には差し支えありませんが、知らない相手に長く使ってもらう・インターネットに広く公開する用途には不向きです。新しいRails/Rubyへの移行は、これ自体が本腰の作業になるため、別プロジェクトとして扱う予定です。
- Render.comなどのPaaSへの配置は、現状のdatabase.ymlやstart.sh/stop.shの仕組み(Calypsoのrbenv+リバースプロキシ前提)とは別の対応(`DATABASE_URL`対応、`Procfile`など)が必要で、まだ着手していません。
- Node.jsをgemで同梱する(`mini_racer`)案も検討しましたが、この版数の組み合わせではネイティブビルドに失敗したため見送りました。システムにNode.jsを別途用意する前提のままにしています。
