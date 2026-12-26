# Plane日本向け運用手順

## 状態確認

```bash
./bin/plane-jp verify --running
docker compose \
  -f runtime/plane-app/docker-compose.yaml \
  --env-file runtime/plane-app/plane.env ps
```

## ログ

```bash
./bin/plane-jp logs
./bin/plane-jp logs api
./bin/plane-jp logs worker
./bin/plane-jp logs migrator
```

## バックアップ

```bash
./bin/plane-jp backup
```

Planeを動かしたまま、次の4つを`runtime/plane-app/backup/<日時>/`へ保存します。

- `database.dump`: データベース（`pg_dump`）
- `uploads.tar.gz`: 添付ファイルと画像
- `plane.env`: 設定と秘密値
- `VERSION`: Planeの版

`plane.env`の`SECRET_KEY`は、画面で入れたメールのパスワードなどの暗号化に使われています。
データベースだけ残っていても、この鍵がなければ読み戻せません。バックアップには秘密値が入るので、
暗号化してからVPSの外へ複製してください。古いバックアップは自動では消えません。

## 復元

```bash
./bin/plane-jp restore runtime/plane-app/backup/<日時>
```

今のデータを消して、バックアップの中身に置き換えます。確認のため`RESTORE`と入力します。
別のサーバーへ移すときは、そのサーバーで`install`を済ませ、バックアップのフォルダを写してから
同じコマンドを実行します。URLは移した先の`.env`のものが使われます。
復元できることを、別の環境で定期的に確かめてください。

## 更新

```bash
git pull
./bin/plane-jp upgrade
./bin/plane-jp verify --running
```

`git pull`で、このキットが確かめた新しい版に対応します。`upgrade`は、バックアップ、停止、
公式ファイルの取得と照合、設定の引き継ぎ、増えた設定の追加、起動を順に行います。
作業のあいだPlaneは止まります。当社ではv1.4.1からv1.5.3まで、イメージの取得を含めて
約2分15秒でした。

本番の前にPlane公式のRelease Notesを読み、検証環境に同じバックアップを復元して試します。
前の版へは戻せません。戻すときは、前の版のキットで導入し直し、更新前のバックアップを復元します。

## 障害時の確認順序

1. `docker compose ps`で停止・再起動中のコンテナを確認
2. `migrator`でDBマイグレーション失敗を確認
3. `api`でDB、RabbitMQ、MinIOへの接続エラーを確認
4. `proxy`で証明書、DNS、ポート競合を確認
5. ディスク使用量とメモリ不足を確認

```bash
df -h
free -h
docker system df
```

原因が分からない状態で`docker volume prune`を実行してはいけません。Planeの本番データを
削除する可能性があります。

## 秘密情報

- `.env`と`runtime/plane-app/plane.env`をGitへ追加しない
- ログや問い合わせへ`plane.env`全体を貼らない
- `/god-mode/`で、招待のない人の登録がオフのままかを確かめる
- 退職者のアカウントを無効化し、管理者権限を定期的に棚卸しする
- 外部公開するWebhookは許可先を限定する
