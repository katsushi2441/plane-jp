# Plane日本向け導入手順

## 1. VPSを準備する

Ubuntu 22.04または24.04、2 vCPU、メモリ4GB以上を用意します。小規模な検証は
4GBでも可能ですが、複数人で継続利用する場合は8GB以上を推奨します。

PlaneはWeb、API、ワーカー、PostgreSQL、Valkey、RabbitMQ、MinIOなど複数の
コンテナで動きます。共有レンタルサーバーには設置できません。

## 2. DNSを設定する

例として`plane.example.jp`を使う場合、VPSのグローバルIPを向けるAレコードを
作成します。IPv6を使わない環境でAAAAレコードだけが残っていると接続失敗の原因に
なるため、実際の構成とDNSを一致させます。

## 3. Dockerを準備する

Docker公式手順でEngineとCompose v2を導入し、次を確認します。

```bash
docker --version
docker compose version
```

## 4. 導入キットを取得する

```bash
git clone https://github.com/katsushi2441/plane-jp.git
cd plane-jp
cp .env.example .env
```

`.env`を編集します。

```dotenv
PLANE_DOMAIN=plane.example.jp
PLANE_SCHEME=https
PLANE_HTTP_PORT=80
PLANE_HTTPS_PORT=443
PLANE_CERT_EMAIL=admin@example.jp
```

## 5. Planeを準備する

```bash
./bin/plane-jp install
```

このコマンドは公式リリースの3ファイルを固定URLから取得し、SHA-256を検証します。
`runtime/`は秘密値を含むので、消したり作り直したりしません。
その後、危険な初期パスワードをランダム値へ置換し、URL、CORS、Caddyの自動HTTPSを
設定します。生成した値は`runtime/plane-app/plane.env`にだけ保存され、Git管理されません。

## 6. 起動・確認する

```bash
./bin/plane-jp start
./bin/plane-jp verify --running
```

起動直後はマイグレーションと初期化に時間がかかります。当社の検証機（16コア）では、
イメージ取得済みの状態で最初の起動に約2分30秒かかりました。イメージは合わせて約3GBです。確認が失敗した場合は、
数分待ってからログを確認します。

```bash
./bin/plane-jp logs migrator
./bin/plane-jp logs api
./bin/plane-jp logs proxy
```

## 7. 日本語と日本時間へ切り替える

最初の管理者アカウントを作成後、プロフィールから`Settings`、`Preferences`、
`Language and time`を開きます。

- Language: `日本語`
- Timezone: `Asia/Tokyo`
- Week start: 組織の運用に合わせて月曜日または日曜日

言語はユーザーごとの設定で、日本語のブラウザで開いても最初は英語とUTCです。メンバー招待後、
各利用者にも同じ設定を案内します。日本語にしても、一部の見出し、日付、管理画面`/god-mode/`、
ログイン画面、メールは英語のままです。

## 8. 招待のない人の登録を止める

初期値では、URLを知っている人なら誰でもアカウントを作れます。`/god-mode/`を開き、
`Authentication`の`Allow anyone to sign up even without an invite`をオフにします。
オフにすると、アカウントを作れるのは招待メールのリンクから登録した人だけになります。
招待した人でも、サイトを直接開いて登録すると`Sign up disabled`と断られます。
招待される人には「メールのリンクから開いて登録する」と伝えてください。先にメールの設定が必要です。

アカウントは作ったのにワークスペースへ入れない人は、参加が済んでいません。招待メールのリンクを
もう一度開き、`Accept`を押します。

## 9. メールを設定する

`/god-mode/`の`Email`に、送信用のメールサーバーを入れます。招待と通知に使います。
通知は5分ごとにまとめて送られます。文面は英語で、変更の時刻はUTC（日本時間の9時間前）です。

## 10. 状態の名前と時刻を日本向けにする

プロジェクトを作ると、状態の名前は英語、時刻はUTCで始まります。UTCのままサイクルを作ると、
1月4日〜15日のサイクルが、日本時間の1月4日9時から16日8時59分までになります。
あとで直しても作ってあるサイクルは動かないので、先に変えます。

```bash
export PLANE_BASE_URL=https://plane.example.jp
export PLANE_API_KEY=<個人アクセストークン>
python3 tools/ja_project.py <ワークスペースのURLの名前>          # 変わる内容の確認だけ
python3 tools/ja_project.py <ワークスペースのURLの名前> --apply  # 変える
```

変えるのは、名前が初期値のままの状態と、タイムゾーンだけです。

## 11. Backlogから移行するときの順序

最初から全案件を移さず、次の順番で小さく検証します。

1. 組織、チーム、プロジェクトを作る
2. 状態、優先度、担当者、期限の対応表を決める
3. 代表プロジェクト1件を手作業またはCSV/APIで試験移行する
4. コメント、添付ファイル、Wiki、通知の扱いを確認する
5. 利用者5人程度で1週間並行運用する
6. バックアップから復元できることを確認して本移行する

BacklogとPlaneはデータ構造が同一ではありません。「種別」「カテゴリー」「マイルストーン」
を機械的に移す前に、PlaneのLabel、Cycle、Moduleのどれへ対応させるかを決めてください。
作業項目の種類（Work item type）と独自の項目は、Community Editionにはありません。
