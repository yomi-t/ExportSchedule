# ルーム機能の準備(アカウントの持ち主が行う作業)

ルーム機能の開発と公開に必要な設定のうち、Apple、Cloudflare、GitHub のアカウントでの操作が必要なものをまとめる。画面の項目名は、変わることがある。

**秘密の値(API トークン、`.p8` の中身、パスワード)は、チャットやコミットに含めない。** 登録は、各コマンドの入力欄か、各サービスの画面で行う。

## 一覧

| 順 | 作業 | 必要になる時点 |
|---|---|---|
| 1 | Cloudflare のアカウントと `wrangler login` | M1(staging への公開) |
| 2 | App ID の設定(2 つ) | M2(実機の確認) |
| 3 | APNs の認証キー | M1 の送信確認、M4 |
| 4 | ドメインを Cloudflare で管理する | M3(招待リンク) |
| 5 | Cloudflare の API トークンと GitHub の Secrets | 自動デプロイを使う前 |
| 6 | App Store 用のプロビジョニングプロファイルの作り直し | entitlements を追加したあと、`main` へのリリース前 |

## 1. Cloudflare のアカウント

1. https://dash.cloudflare.com/sign-up でアカウントを作る(持っていれば不要)。無料プランでよい。メールの確認と、2 要素認証の設定をする。
2. ターミナルでログインする。ブラウザが開くので、許可する。

   ```bash
   cd /Users/taigaito/ExportSchedule/server && npm ci && npx wrangler login
   ```

3. 終わったら知らせる。そのあと、AI アシスタントが、確認を取ってから次を行える: D1(staging)の作成、`wrangler.jsonc` への ID の記入、マイグレーションの適用、staging への公開。
4. staging の開発用の合言葉は、公開のあとに、自分で登録する。長いランダムな文字列を使い、パスワード管理アプリに保存する。

   ```bash
   cd /Users/taigaito/ExportSchedule/server && npx wrangler secret put DEV_ATTESTATION_SECRET --env staging
   ```

5. シミュレーターで使う場合は、同じ合言葉を `ios/Secrets.xcconfig` の `ROOM_DEV_ATTESTATION_SECRET[config=Debug]` にも書く(このファイルはコミットされない)。`//` を含まない文字列にする。

初回の公開では、`workers.dev` のサブドメイン名を決めるように求められることがある。

## 2. App ID の設定

Debug と Release で Bundle ID が違うため、**両方**に設定する。

- `com.taiga.ito.ExportSchedule`(Release)
- `com.taiga.ito.ExportSchedule.debug`(Debug)

1. https://developer.apple.com/account → Certificates, Identifiers & Profiles → Identifiers を開く。
2. 上の 2 つを開く。`.debug` が一覧になければ、「+」→ App IDs → App で、Explicit の Bundle ID として登録する。
3. 次の 3 つにチェックを入れて、保存する。
   - Push Notifications(証明書の作成は不要。3 のキーを使う)
   - Associated Domains
   - App Attest
4. 保存すると、既存のプロビジョニングプロファイルが無効になるという警告が出ることがある。配布済みのアプリには影響しない。ただし、次のリリースの前に、6 が必要になる。

## 3. APNs の認証キー

1. 同じ画面の Keys → 「+」。
2. 名前を入力し、Apple Push Notifications service (APNs) にチェックを入れる。環境を聞かれたら、Sandbox と Production の両方を選ぶ。
3. `.p8` ファイルをダウンロードする。**ダウンロードは 1 回しかできない。** パスワード管理アプリなどの安全な場所に保管し、リポジトリのフォルダには置かない。
4. Key ID を控える(Team ID は `2KUQ5AS45S`)。Key ID は秘密ではないので、チャットで伝えてよい。
5. Worker への登録は、送信の処理を作るときに、コマンドを案内する。

## 4. ドメイン

招待リンク(Universal Link)と、本番の API で使う。

1. 使うドメインを決める。サブドメイン(例: `rooms.example.com`)でもよい。
2. そのドメインを、Cloudflare に追加する(Add a domain)。ネームサーバーを、Cloudflare が表示するものに変える。
3. すでにサイトやメールで使っているドメインの場合は、切り替える前に、DNS レコードがすべて移されていることを確認する。
4. ドメイン名(使うサブドメインも)を知らせる。

## 5. API トークンと GitHub の Secrets

自動デプロイ(`server-deploy.yml`)を使う前に行う。本番への公開には、先に本番の D1 を作成して、`wrangler.jsonc` に ID を記入する必要がある。

1. Cloudflare の My Profile → API Tokens → Create Token で、「Edit Cloudflare Workers」のテンプレートを選ぶ。権限に Account の D1: Edit を追加し、対象を自分のアカウントに絞る。
2. GitHub に登録する。値は、コマンドの入力欄に貼り付ける。

   ```bash
   gh secret set CLOUDFLARE_API_TOKEN --repo yomi-t/ExportSchedule
   ```

   ```bash
   gh secret set CLOUDFLARE_ACCOUNT_ID --repo yomi-t/ExportSchedule
   ```

## 6. プロビジョニングプロファイルの作り直し

アプリに entitlements を追加したあと(M2 以降)、`main` にリリースする前に行う。CI は読み取り専用(`readonly: true`)なので、手元で作り直す必要がある。

`MATCH_GIT_URL` と `MATCH_PASSWORD` を環境変数に設定した状態で実行する。Apple ID のログインを求められる。

```bash
cd /Users/taigaito/ExportSchedule/ios && bundle install && bundle exec fastlane match appstore --force
```

## あとで必要になる作業(M8)

- App Store Connect の App Privacy の申告
- プライバシーポリシーの更新と公開
