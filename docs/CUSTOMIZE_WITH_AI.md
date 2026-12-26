# AIエージェントでPlaneをカスタマイズするときの指示

Plane本体を直接改変する前に、設定、API、Webhook、Integrationで実現できないかを確認します。
本体変更が必要な場合は、上流`makeplane/plane`の対象リリースから作業ブランチを作り、
導入キットとアプリ本体を別リポジトリで管理してください。

AIエージェントには最低限、次を渡します。

```text
Plane Community Edition v1.5.3を利用しています。
目的、現在の運用、期待する入力と出力を確認してから変更してください。
最初に設定・API・Webhookで実現できるか調査し、本体改変は最後の手段にしてください。
秘密値、個人情報、本番DBを出力・コミットしないでください。
変更前にバックアップと復元手順を提示してください。
変更後は日本語UI、権限、通知、モバイル表示、バックアップをテストしてください。
AGPL-3.0の条件と上流との差分をREADMEに記録してください。
```

Backlog移行をAIへ依頼するときは、項目対応表を先に作らせ、10件程度の試験データで
結果を確認してから全件処理へ進みます。

## AIからPlaneを読み書きする

公式のMCPサーバー`plane-mcp-server`（PyPI・MIT）を、自社のPlaneにつなげます。
0.3.7をCommunity Edition v1.5.3につなぎ、作業項目の一覧・作成・更新・検索、
コメント、サイクル、モジュール、状態、ラベルが動くことを確かめました。
ページの一覧と作成、作業項目の件数、PQLでの絞り込みは、Community Editionでは使えませんでした。

```bash
claude mcp add plane \
  -e PLANE_API_KEY=<個人アクセストークン> \
  -e PLANE_WORKSPACE_SLUG=<ワークスペースのURLの名前> \
  -e PLANE_BASE_URL=https://plane.example.jp \
  -- uvx --python 3.12 plane-mcp-server==0.3.7 stdio
```

トークンは作った人と同じ権限を持ちます。AI用のアカウントを作り、必要なプロジェクトだけに入れてください。
