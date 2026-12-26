# Plane JP Deployment Kit

Backlogの代替候補となるオープンソースのプロジェクト管理システム
[Plane](https://github.com/makeplane/plane)を、日本の組織が自社サーバーへ
安全に導入・運用するための非公式キットです。

Plane本体には日本語UIが収録されています。本リポジトリは翻訳フォークではなく、
公式Community Editionの取得、改ざん検知、日本向け初期設定、検証、バックアップ、
更新を一つの入口にまとめます。

## このキットが行うこと

- Plane公式リリース`v1.5.3`のCompose、環境テンプレート、管理スクリプトを取得
- GitHub Releaseに記録されたSHA-256で3ファイルを検証
- PostgreSQL、RabbitMQ、MinIO、Django、Live Serverの秘密値を自動生成
- 独自ドメイン、HTTPS、CORS、公開ポートを一括設定
- Docker Compose設定と危険な初期値が残っていないことを自動検査
- 開始、停止、ログの確認を共通CLIから実行
- 動かしたままのバックアップ（`pg_dump`・添付ファイル・`plane.env`）と、そこからの復元
- 新しい版への更新（バックアップ、設定の引き継ぎ、増えた設定の追加、起動まで）
- プロジェクトの状態の名前を日本語にし、時刻を日本時間にする（`tools/ja_project.py`）

2026年12月27日に、v1.5.3の新規導入、v1.4.1からの更新、別の環境への復元を実際に動かして
確かめました（httpでの確認です。Let's EncryptによるHTTPSは確かめていません）。
以前のv1.4.1版のキットは、公式のComposeが指す`minio/minio`のイメージを取得できなくなり、
新しく導入できません。v1.5.3版を使ってください。

## 必要な環境

- Ubuntu 22.04または24.04を推奨
- 2 vCPU以上
- メモリ4GB以上、実運用は8GB以上を推奨
- Docker EngineとDocker Compose v2
- 公開する場合はサブドメインのDNS A/AAAAレコード

共有レンタルサーバーでは動きません。VPSまたはクラウドVMが必要です。

## クイックスタート

```bash
git clone https://github.com/katsushi2441/plane-jp.git
cd plane-jp
cp .env.example .env
```

`.env`の`PLANE_DOMAIN`と`PLANE_CERT_EMAIL`を自分の値に変更します。

```bash
./bin/plane-jp install
./bin/plane-jp start
./bin/plane-jp verify --running
```

ブラウザで設定したURLを開き、最初の管理者を作成します。その後、プロフィールの
`Settings`、`Preferences`、`Language and time`で言語を`日本語`、
タイムゾーンを`Asia/Tokyo`へ変更します。

公開する前に、次の3つを済ませます。理由は[日本語導入手順](docs/INSTALL_JA.md)にあります。

1. `/god-mode/`の`Authentication`で、招待のない人の登録を止める（初期値は誰でも登録できます）
2. `/god-mode/`の`Email`で、送信用のメールサーバーを設定する
3. サイクルを作る前に、プロジェクトの時刻を日本時間にする（`tools/ja_project.py`）

## 日常運用

```bash
./bin/plane-jp logs
./bin/plane-jp backup
./bin/plane-jp restore runtime/plane-app/backup/<日時>
./bin/plane-jp restart
git pull && ./bin/plane-jp upgrade
```

`upgrade`は最初にバックアップを取ります。バックアップは別のサーバーにも保管します。

詳しい手順は[日本語導入手順](docs/INSTALL_JA.md)と
[運用手順](docs/OPERATIONS_JA.md)を参照してください。

## ライセンスと関係

この導入キットは非公式で、Plane Software, Inc.とは関係ありません。
本リポジトリ独自のスクリプトと文書はMIT Licenseです。Plane本体は
AGPL-3.0で提供されます。詳しくは[NOTICE.md](NOTICE.md)を参照してください。
