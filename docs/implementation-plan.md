# ルーム機能 実装計画(ドラフト v0.1)

要件は `docs/room-feature-requirements.md`、テストは `docs/qa.md` を参照する。この文書は、第 1 段階(アカウントなしのルーム機能)を、どの順番で、どう分けて作るかを定める。

## 1. 前提と方針

| 項目 | 決定 |
|---|---|
| サーバー | Cloudflare Workers + D1。同じリポジトリで管理する |
| リポジトリ構成 | 見直す。iOS アプリを `ios/` に移し、`server/` などを並べる(3 章) |
| ブランチ | 長く続く開発ブランチ(`feature/rooms`)で作り、完成してから `main` にマージする |
| ドメイン | すでに持っている、または用意できる。招待リンク(Universal Link)と API に使う |
| 対象範囲 | 要件文書の第 1 段階(ログインなし。日付・日時の両モード、投票、管理者、復旧用コード、自動更新、確定時の通知) |
| 工数の表し方 | 期間ではなく、相対的な大きさ(S / M / L)で表す |

### 1.1 既存のリポジトリの事情

- `main` へのプッシュで、`cd.yml` が fastlane を実行し、**App Store Connect に提出まで自動で行う**。そのため、ルーム機能は、完成するまで `main` に入れない。
- `develop` ブランチがある。PR を `main` に出すときは、`pr-check.yml` が、バージョン番号の更新とリリースノートを必須とする。
- アプリの entitlements ファイルが、まだない。プッシュ通知、Associated Domains、App Attest のために、新しく追加する。
- 祝日の除外と曜日指定(PR #5)、リポジトリの再編(PR #4)は、`develop` にマージ済み(2026-12-04)。`main` には、まだ入っていない。

## 2. 進め方の全体像

```
M0 準備 ─→ M1 サーバー基盤 ─→ M2 アプリ基盤 ──[ゲート G1: App Attest]──→ M3 作成・参加・提出
                                                                              │
                                                                              ▼
                M9 リリース ←─ M8 仕上げ ←─ M7 復旧・自動更新 ←─ M6 権限・条件変更 ←─ M5 投票 ←─ M4 確定・通知
```

- M1 と M2 は、API の取り決め(要件文書の第 14 章)ができているので、サーバーとアプリで、並行して進められる。
- M3 以降も、各マイルストーンを「サーバー」と「アプリ」の 2 つの PR に分けると、並行できる。
- 各マイルストーンは、`feature/rooms` に向けた PR で、マージする。完了の条件は、`docs/qa.md` の ID で示す。

## 3. リポジトリ構成の見直し

### 3.1 構成案

```
ExportSchedule/(リポジトリのルート)
├─ ios/                          ← 現在のルート直下の iOS 関連を移す
│  ├─ ExportSchedule.xcodeproj
│  ├─ ExportSchedule/            (アプリのソース)
│  ├─ ExportScheduleTests/
│  ├─ fastlane/、Gemfile、Gemfile.lock、.ruby-version
│  ├─ InfoPlistAdditions.plist
│  └─ Secrets.xcconfig(.example)
├─ server/                       ← Cloudflare Workers(TypeScript)
│  ├─ src/、migrations/(D1)、test/
│  ├─ wrangler.jsonc、package.json
├─ shared/                       ← 言語をまたいで共有するもの
│  └─ test-vectors/              (Swift と TypeScript で共通の、空き計算のテストデータ)
├─ web/                          ← 第 2 段階で追加(今は作らない)
├─ docs/
├─ .github/workflows/
├─ AGENTS.md、CLAUDE.md
```

### 3.2 移動の手順と注意点

- `git mv` で移し、履歴を保つ。Xcode のプロジェクトは、ソースと一緒に移すので、内部の相対パスは、そのまま使える。
- 直す箇所:
  - `.github/workflows/pr-check.yml`、`cd.yml`: 作業ディレクトリ、`xcodeproj` のパス、バージョン確認のスクリプトのパス。
  - `fastlane/Fastfile`: `path: "ExportSchedule.xcodeproj"`(`ios/` から実行する形にそろえる)。
  - `AGENTS.md`: プロジェクト概要、ビルド・テストのコマンド。
  - `.gitignore`: `Secrets.xcconfig`、`*.p8` の位置。
- `cd.yml` は、`ios/**` の変更だけをトリガーにする(サーバーだけの変更で、アプリがリリースされないように)。
- 追跡されていないローカルのファイル(`Secrets.xcconfig`、`AuthKey_fastlane.p8`)は、手元で移す。
- **注意**: `cd.yml` は、`main` に入ったときにしか動かない。再編の PR を `main` に入れる前に、`fastlane` のレーンをローカルで確認し、パスの直し漏れを防ぐ。
- 再編は、**ルーム機能とは別の PR**で、先に行う(`develop` に入れる。実施済み)。
- 再編だけを `main` に入れることはしない(`main` への取り込みは、そのままリリースになるため)。次のリリースで、`develop` の他の変更と一緒に `main` に入れる。そのときに、`cd.yml` と fastlane のレーンが、新しいパスで動くことを確認する(ローカルでは、まだ確認できていない)。

## 4. ブランチと環境

### 4.1 ブランチ

- `feature/rooms` を、`develop` から切る(再編の PR のあと)。
- マイルストーンごとの PR は、`feature/rooms` に向けて出す。`develop` との差が開かないよう、定期的に `develop` を取り込む。
- 完成後に、`feature/rooms` → `develop` → `main` の順にマージする。`main` への PR では、バージョン番号の更新とリリースノートが必要。

### 4.2 環境

| 環境 | サーバー | アプリ |
|---|---|---|
| 開発(staging) | Workers の別環境、別の D1 | Debug ビルド。APNs はサンドボックス、App Attest は開発環境 |
| 本番 | 本番の Workers と D1 | Release ビルド。APNs と App Attest は本番 |

- API のベース URL は、ビルドの設定ごとに、`xcconfig` で切り替える。
- サーバーは、**アプリより先に**本番へ公開する。API は、`/v1` の後方互換を保つ。

## 5. マイルストーン

大きさ: S(小)/ M(中)/ L(大)。

### M0. 準備(S)

- (完了)`feature/date-select-week` の作業を、`develop` にマージする。
- (完了)リポジトリの再編(3 章)の PR を、`develop` にマージする。
- Apple Developer の設定: App ID に、Push Notifications、Associated Domains、App Attest(DeviceCheck)を追加する。APNs の認証キー(`.p8`)を作成する。
- Cloudflare の設定: アカウント、ドメインの登録、D1(staging と本番)、Queues、API トークン。請求のアラートを設定する。
- GitHub の Secrets の追加: Cloudflare の API トークン、APNs のキーなど。
- `feature/rooms` を切る。
- **完了の条件**: 再編後に、PR Check が通る。`feature/rooms` が使える。

### M1. サーバーの基盤(M)

- `server/` の作成: Wrangler、TypeScript、テスト環境(Vitest と Workers 用のテスト実行環境。導入時に、公式の最新の手順を確認する)。
- D1 のマイグレーション: `credentials`、`attested_keys`、`rooms`、`participants`、`submissions`、`polls`、`votes`(要件の第 13 章)。
- `POST /v1/tokens`: App Attest の attestation の検証、トークンの発行、レート制限。
- 共通の仕組み: 認証(トークン)、エラーの形式、リクエストの検証、`ETag`、ログ。
- CI: `server-ci.yml`(型チェック、テスト)、`server-deploy.yml`(`main` で本番、手動で staging)。
- **スパイク(小さな試作)**:
  - D1 の `db.batch()` が、トランザクションとして動くか(QA の C7-01)。
  - Workers から、APNs(サンドボックス)に通知を送れるか(JWT の署名、HTTP/2)。
- **完了の条件**: トークン発行 API が、staging で動く。スパイクの結果が、文書に記録されている。

**進み具合(2026-12-08)**

- 手元で完了: `server/` の土台、D1 のマイグレーション、`POST /v1/tokens`(開発用の合言葉のみ)、認証、エラーの形式、本体の検証、`ETag` の部品、ログ、テスト、`server-ci.yml`。
- スパイク(`db.batch()`): 公式ドキュメントに、1 つのトランザクションとして実行し、失敗したら全体を取り消すとある。ローカルのテストでも確認した(`server/test/database.test.ts`)。staging での確認は未実施。
- staging: D1(`exportschedule-staging`、アジア太平洋)を作成し、マイグレーションを適用して、Worker(`exportschedule-api-staging`)を公開した(2026-12-07)。証明なしの呼び出しは `403`、短時間の連続した呼び出しは `429` になることを確認した(レート制限は近似で、集計が少し遅れて反映される)。開発用の合言葉は、まだ登録していない。
- App Attest の検証(2026-12-08): `POST /v1/challenges` と、`POST /v1/tokens` の attestation の検証を実装した。テストは、同じ構造のテスト用の証明書で行っている。**実機の attestation では未確認**(ゲート G1 で確認する)。staging には、2026-12-09 に反映した(マイグレーション `0002` の適用と、公開)。`POST /v1/challenges` が `201`、不正な attestation が `403` になることを確認した。
- 公式ドキュメントとの照合(2026-12-08): 「Validating apps that connect to your server」の attestation の手順 1〜9 は、実装と一致した。Apple が公開している本物のサンプル(`server/test/fixtures/apple-sample.json`)で、証明書の連なり(Apple のルートまで)・鍵の ID・アプリ ID・カウンター・環境・nonce の検証が通ることを確認した(サンプルは `clientDataHash` にチャレンジをそのまま使っているため、検証関数は `clientDataHash` を受け取る形にした)。手順 10・11(`authData` の拡張にある、起動時の検証カテゴリーとアプリのバージョン)は未実装。macOS 向けの `aclBlob` の確認も未実装。
- `server-deploy.yml`(2026-12-08): 追加した。一度も実行していない。GitHub の Secrets と、本番の D1 の ID が必要。手動の実行(staging)は、ファイルが `main` に入るまで使えない。
- 未完了: APNs の送信確認(APNs の認証キーが必要)、本番の D1。
- 手順: アカウントの持ち主が行う準備は、`docs/setup-guide.md` にまとめた。

### M2. アプリの基盤(M)

- entitlements の追加(プッシュ通知、Associated Domains、App Attest)。
- `Services/` に、ルーム API のクライアント(`RoomProviding` と、`URLSession` の実装)。
- App Attest のクライアント(DeviceCheck を import するのは、1 つのファイルだけにする)。
- キーチェーンの保存(同期あり。Security を import するのは、1 つのファイルだけにする)。トークンの取得と発行の流れ。
- 設定タブ: デフォルトの表示名、復旧用コードの表示(表示だけ。復旧の処理は M7)。
- エラーの対応、モックを使ったテスト。
- **ゲート G1(App Attest の CPU 時間)**: 実機で attestation を取り、staging の Worker で検証して、CPU 時間を測る。
  - 無料プランの上限(10ms)に収まる → 採用を確定する。
  - 収まらない → App Attest を外す(レート制限のみ)。または、有料プラン(月 $5)にするかを判断する(要件 6.1)。
- **完了の条件**: 実機で、トークンが発行され、キーチェーンに保存される。G1 の判断が出ている(QA の B1-01〜B1-08、C1、C2)。

**進み具合(2026-12-25)**

- 実装済み: entitlements(プッシュ通知、App Attest)、`RoomProviding` と `URLSession` の実装、App Attest のクライアント、キーチェーンの保存、トークンの取得と発行の流れ、設定タブ(表示名、復旧用コードの表示)、テスト。
- 確認済み: シミュレーターから、ローカルのサーバーに対して、開発用の合言葉でトークンを取得し、保存できる。
- 確認済み(2026-12-26): シミュレーターから、staging に対しても、開発用の合言葉でトークンを取得し、保存できる。staging の D1 に、資格情報が 1 件できる。
- 確認済み(2026-12-26): 実機(開発用ビルド)で、App Attest を使ってトークンを取得し、保存できる。短時間に繰り返すと、`/v1/challenges` が `429` を返し、少し待つと成功する。
- ゲート G1 の計測(staging、7 回): `POST /v1/tokens` の CPU 時間は、初回が 13ms、2 回目以降の 6 回が 3〜4ms。`POST /v1/challenges` は 0〜2ms。すべて成功した。
- **G1 の判断(2026-12-26): App Attest を採用する。** 初回の 10ms 超えは、たまの超過として許容する。公開後に `Exceeded CPU limit` が出るようなら、外すか、有料プランにするかを選び直す。
- 未確認: 同期ありのキーチェーンの挙動(QA の C1)。
- 未対応: Associated Domains の entitlement は、ドメインが決まる M3 で追加する。接続先の URL は、`Secrets.xcconfig` で設定する(本番は未定)。

### M3. ルームの作成・参加・提出(L)

縦に通す、最初の大きなマイルストーン。

- **サーバー**:
  - `POST /v1/rooms`、`GET /v1/invites/{token}`、`POST /v1/invites/{token}/join`
  - `GET /v1/rooms/{id}`(`revision` の `ETag`)
  - `PUT` / `DELETE /v1/rooms/{id}/submission`
  - 提出の検証(要件 14.5)、期間と人数の上限、書き込みの省略(ハッシュ)
  - Universal Link 用の `apple-app-site-association` の配信
- **アプリ**:
  - Models、候補の計算(`Logic/` に、Foundation のみの純粋なロジックとして追加し、空き人数の集計、絞り込み、並び替えを行う)
  - ルームの条件から、既存の `FreeSlotSettings` / `FreeDaySettings` を作る変換(タイムゾーンを含む)
  - **`FreeDaySettings` に `bufferMinutes` を追加**し、`FreeDayCalculator` に反映する(QA の F-03)
  - 既存のプレビューのドラッグ編集の部品を、提出画面でも使えるように切り出す
  - ルームタブ(一覧、作成、参加確認、提出)、Universal Link の受け取り
  - ViewModel: ルーム一覧、ルーム詳細、提出
- **共通**: `shared/test-vectors/` に、空き計算のテストデータを追加し、Swift のテストから使う。
- **ゲート G2(Universal Link)**: ドメインの設定と `apple-app-site-association` が、実機で動く(QA の C3)。
- **完了の条件**: 2 台の実機で、ルームを作成し、招待リンクで参加し、提出できる(QA の B2、B3、B4 の主要な項目)。

### M4. 候補の表示・確定・通知(L)

- **サーバー**: `confirm` / `unconfirm`(`state_version` の条件付き更新)、`PUT /v1/me/push-token`、Queues の送信処理、APNs の送信(約 40 件ずつ)。
- **アプリ**: 候補リスト、絞り込み、ヒートマップ、枠の詳細、確定画面、確定結果(カレンダーへの追加、テキストのコピー)、通知の許可の依頼、通知からのルームの表示。
- **完了の条件**: 実機で、確定と取り消しの通知が届く。同時に確定を押して、二重にならない(QA の B5、B7、B12、C4)。

### M5. 投票(S〜M)

- **サーバー**: `poll`、`poll/close`、`poll/votes`。
- **アプリ**: 投票の開始(候補の選択)、投票、結果の表示、終了。確定時の自動終了。
- **完了の条件**: QA の B6。

### M6. 権限・参加者の管理・条件の変更(L)

- **サーバー**: 権限設定の保存と、操作ごとの検証(作成者、管理者、参加者)、管理者の指名・解除、参加者の削除、退出、招待リンクの再発行・無効化、ルームの削除、条件の変更(条件の版、期間伸長の上限の検証)、再提出を求める通知。
- **アプリ**: ルーム設定の画面、権限設定の画面、参加者の管理、リンクの再発行の提案、「再提出待ち」の表示。
- **完了の条件**: QA の B8、B9、B10、B15。

### M7. 復旧と自動更新(M)

- **サーバー**: `POST /v1/recover`(復旧用コード + App Attest)、`POST /v1/me/recovery-code`。
- **アプリ**: 復旧用コードの再表示・再発行・入力、`BGAppRefreshTask`、起動時・復帰時の更新、手動で固定した日の保存(端末内)と警告、同じ内容は再提出しない。
- **完了の条件**: QA の B11、B13、C5。

### M8. 仕上げ(M)

- ローカライズ: `room.*` などのキーを、`Localizable.xcstrings` に、日本語・英語で追加する(`AGENTS.md` の規約に従う)。
- アクセシビリティ、ダークモード、iPad の確認。
- 負荷の確認: 100 人 × 15 日、50 人 × 30 日のデータを用意し、画面の表示と、サーバーの CPU 時間を測る(QA の B5-09、B17)。
- QA の実施: B の全章と、C の残り。
- 公開の準備(7 章)。
- TestFlight での確認(内部 → 外部)。
- **完了の条件**: QA の P0 がすべて通り、P1 の既知の問題が記録されている。

### M9. リリース(S)

- サーバーを、本番に公開する(後方互換を確認)。
- `feature/rooms` → `develop` → `main`。バージョン番号を更新し、リリースノートを書く。
- `cd.yml` による、App Store への提出。
- 公開後の監視: Workers のログと CPU 時間、D1 の書き込み数と容量、Queues の使用量、通知の送信失敗。
- 戻し方の手順を、事前に決めておく(サーバーの不具合は、前のバージョンに戻す。アプリの不具合は、修正版を出す)。

## 6. テストの方針

| 対象 | 方法 |
|---|---|
| アプリの `Logic/`、ViewModel | Swift Testing。ルーム API は、`MockRoomProviding` で差し替える(既存の規約と同じ) |
| サーバー | Vitest + ローカルの D1。権限、競合、上限、検証、レート制限を、API のレベルで確認する |
| 共通の計算 | `shared/test-vectors/` のデータを、Swift と TypeScript(将来の Web)の両方のテストで使い、挙動をそろえる |
| 実機 | `docs/qa.md` の B と C を、マイルストーンの完了の条件として実施する |
| 回帰 | 既存機能は、QA の A と D(スモーク)で確認する。ルーム機能が、既存の空き時間・空いてる日に影響していないことを確認する |

`AGENTS.md` の規約どおり、実装を変更したら、テストの更新が必要かを、必ず判断する。

## 7. 公開の準備(M8 で実施)

- **App Privacy の申告**: 収集するデータ(表示名、ルーム名、空き時間、トークンなどの識別子、通知用の端末トークン)を整理して、申告する。
- **プライバシーポリシー**: 空き時間を、サーバーに保存すること、予定の中身は送らないこと、削除の方法を記載する。
- **App Review のガイドライン 1.2(ユーザー生成コンテンツ)**: 表示名とルーム名は、他のユーザーに見える。通報、ブロック、問い合わせ先などが求められる可能性があるため、早めに、最新のガイドラインを確認する。最小限の対策として、参加者の削除、リンクの無効化、表示名・ルーム名の長さの制限、アプリ内の問い合わせ先を用意する。
- **データの保持**: ルームの寿命は、設定しない。D1 の容量(無料プランで 1 つの DB が 500MB)を、定期的に確認する。必要になったら、古いルームの削除を追加する。
- **費用の監視**: Cloudflare の使用量のアラート。無料枠(Workers 10 万リクエスト/日、D1 の書き込み 10 万行/日、Queues 1 万オペレーション/日)の上限に近づいたときの対応(有料プランへの切り替え)を、決めておく。
- **Export compliance**: 暗号化の使用(HTTPS のみ)の申告を確認する。

## 8. リスクとゲート

| リスク | 影響 | 対応 | 確認する時点 |
|---|---|---|---|
| App Attest の検証が、無料プランの CPU 時間(10ms)に収まらない | トークン発行が失敗する | 収まらなければ外す、または有料プラン(G1) | M2 |
| Workers から APNs に送れない(HTTP/2、JWT) | 確定の通知が届かない | M1 のスパイクで確認。だめなら、別の経路(FCM など)を検討する | M1 |
| D1 の `db.batch()` が、期待どおりのトランザクションではない | 確定の競合が防げない | 条件付き更新(状態とバージョンの一致)だけで成り立つ設計にする | M1 |
| Universal Link が動かない(ドメイン、`apple-app-site-association`) | 招待リンクで、アプリが開かない | G2。M3 の最初に確認する | M3 |
| キーチェーンの挙動が、想定と違う(バックアップ、同期) | トークンを失う人が増える | QA の C1 で確認し、復旧用コードの案内を強める | M2 |
| バックグラウンド更新が、実行されない | 自動更新が、古くなる | 最終更新時刻の表示で補う(要件 9) | M7 |
| 審査で、ユーザー生成コンテンツの対応を求められる | 公開が遅れる | M8 で早めに確認し、対策を入れる | M8 |
| リポジトリの再編で、CI や CD が壊れる | リリースできなくなる | 別の PR で先に行い、fastlane を、ローカルで確認する | M0 |
| ルームの増加で、D1 の容量や書き込み数が、無料枠を超える | エラーが出る | 監視と、有料プランへの切り替え | M9 以降 |

## 9. 実装中に更新するドキュメント

- `AGENTS.md`: 新しいディレクトリ構成、サーバーの規約、`Services/` の制約(DeviceCheck は、App Attest のファイルのみ。Security は、キーチェーンのファイルのみ)、`room.*` の String Catalog の規約。
- `docs/room-feature-requirements.md`: 実装で決まったこと、変えた仕様。
- `docs/qa.md`: B と C を、実際の画面・文言・結果に合わせて更新する。F の要確認事項は、判断したら外す。

## 10. 次の一歩

1. Apple Developer と Cloudflare の準備を進める(M0。これは、ユーザーの操作が必要な部分が多い)。
2. `feature/rooms` で、M1 を始める。
