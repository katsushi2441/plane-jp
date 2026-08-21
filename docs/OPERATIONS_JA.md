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

公式スクリプトがPostgreSQL、MinIO、RabbitMQ、Valkeyのデータを
`runtime/plane-app/backup/`へ保存します。バックアップ完了後、暗号化してVPS外へ
複製してください。同じVPS内だけでは、ディスク障害時に本体と同時に失われます。

## 更新

```bash
./bin/plane-jp backup
./bin/plane-jp upgrade
./bin/plane-jp verify --running
```

本番更新前にPlane公式のRelease Notesを読み、検証環境で同じバックアップを復元して
確認します。導入キットが未確認の最新版を検出した場合、`upgrade`は安全のため停止します。
先に`plane-jp`を更新し、対応するComposeと環境変数の変更が確認済みになってから
再実行してください。更新直後は`migrator`、`api`、`worker`の順にログを確認します。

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
- 退職者のアカウントを無効化し、管理者権限を定期的に棚卸しする
- 外部公開するWebhookは許可先を限定する
