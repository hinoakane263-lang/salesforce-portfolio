# 取引先・商談の重複チェック＋一括処理

SalesforceのAccount / Opportunity登録・更新時に重複を検知し、保存を止める個人開発プロジェクトです。模擬エンドユーザーへのヒアリング、要件定義、技術選定、実装、テスト、デモまでを行いました。実際の顧客情報や勤務先のソースコードは含みません。

- 期間：2026-11-20 〜 2026-12-04
- 対象：Account / Opportunity
- APIバージョン：64.0
- 要件定義書：[Google スプレッドシート](https://docs.google.com/spreadsheets/d/1Lz_TK0qta7kWLsZek1BgVFvfXnaWJBLujCZ2lgCnhOA/edit?usp=sharing)
- 要件定義書スナップショット：[requirements-2026-12-02.xlsx](requirements-2026-12-02.xlsx)（2026-12-02時点、7シート）

## 要件

| No. | 要件 | 判定条件 |
|---|---|---|
| R-01 | 取引先の重複チェック（登録時・更新時） | 取引先名＋電話番号。取引先名は大文字・小文字を区別しない |
| R-02 | 商談の重複チェック（登録時・更新時） | 同じ取引先＋同じ商談名。商談名は大文字・小文字を区別しない |
| R-03 | 200件一括登録でもガバナ制限に当たらない | 重複した分だけ止まり、他は保存される |
| R-04 | 更新時も重複チェックする | 照合項目を変更した時だけ判定し、自分自身は検索対象から除く |

重複時は保存を止め、エラーメッセージに既存レコード名を表示します。電話番号が空の取引先、取引先または商談名が空の商談はチェック対象外です。電話番号のハイフン・空白の違いは別レコードとして扱います。

## Apexを採用した理由

入力規則だけでは他の既存レコードを検索できず、同じ一括処理内に入っているレコード同士の重複も検知できません。そのため、保存前に既存レコードと処理対象をまとめて照合し、重複したレコードだけに `addError` でエラーを付けられるApexトリガーハンドラーを採用しました。

- トリガーは振り分けだけを行い、ロジックはAccount用・Opportunity用のハンドラークラスに分離
- SOQLはループ外で1回だけ実行し、200件一括処理でもガバナ制限に配慮
- 既存レコードだけでなく、同じ処理内の先行レコードもMapで照合
- 更新時は照合項目が変わったレコードだけを対象にし、自分のIdを既存検索から除外
- 共有設定で参照できない既存レコードも検知するため、照合は `without sharing` と `WITH SYSTEM_MODE` で実施。既存レコードの更新・削除は行わず、エラーには既存レコード名のみ表示

## 実装資材

| 種別 | ファイル | 役割 |
|---|---|---|
| トリガー | [AccountDuplicateTrigger.trigger](force-app/main/default/triggers/AccountDuplicateTrigger.trigger) | Accountの登録・更新をハンドラーへ振り分け |
| トリガー | [OpportunityDuplicateTrigger.trigger](force-app/main/default/triggers/OpportunityDuplicateTrigger.trigger) | Opportunityの登録・更新をハンドラーへ振り分け |
| ハンドラー | [AccountDuplicateHandler.cls](force-app/main/default/classes/AccountDuplicateHandler.cls) | 取引先名＋電話番号の重複判定 |
| ハンドラー | [OpportunityDuplicateHandler.cls](force-app/main/default/classes/OpportunityDuplicateHandler.cls) | 取引先＋商談名の重複判定 |
| テスト | [DuplicateRecordHandlerTest.cls](force-app/main/default/classes/DuplicateRecordHandlerTest.cls) | 一括・更新・自己除外・部分成功の検証 |

Salesforce DX形式で配置しています。各Apexクラス・トリガーには対応する `-meta.xml` を含みます。

## テスト結果

2026-11-24に個人Developer Editionで実行し、単体テスト4件すべてが通過しました。

| テスト | 確認内容 | 結果 |
|---|---|---|
| `accountsRejectDuplicatesInTwoHundredRows` | 取引先200件。既存重複1件、処理内重複1件を拒否し、残り198件を保存 | 通過 |
| `opportunitiesRejectDuplicatesInTwoHundredRows` | 商談200件。既存重複1件、処理内重複1件を拒否し、残り198件を保存 | 通過 |
| `updatesRejectDuplicates` | 取引先・商談を重複する値へ更新すると拒否。照合項目を変えない説明更新は保存可能 | 通過 |
| `insertsTwoAccountsWhenAllPhonesAreBlank` | 電話番号が空の同名取引先2件は保存可能 | 通過 |

| 対象 | カバレッジ |
|---|---:|
| 全体 | 98% |
| AccountDuplicateHandler | 100% |
| OpportunityDuplicateHandler | 97% |
| AccountDuplicateTrigger | 100% |
| OpportunityDuplicateTrigger | 100% |

実機でも、2026-11-21に登録時、2026-11-25に更新時のエラー表示と、照合項目を変えない更新が保存できることを確認しました。2026-12-02のデモで、模擬エンドユーザーの音嶋さんからR-04の承認を得ています。

200件処理はApexテストで確認しています。Data Import Wizard等を使った実機インポートは未実施です。

## デプロイ・テスト

このフォルダでSalesforce CLIを使う場合の手順です。

```bash
sf project deploy start --source-dir force-app
sf apex run test --class-names DuplicateRecordHandlerTest --code-coverage --wait 10
```
