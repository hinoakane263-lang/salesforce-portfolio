# トレーサビリティマトリクス

PJ2「問い合わせ自動振り分け＋Agentforce Service Agent」の要件、設計判断、課題、実装資材、テストの対応表である。

| 要件ID | 要件概要 | 設計判断ID | 課題ID | 関連資材 | テストケースID |
|---|---|---|---|---|---|
| R-01 | 種類を判定して自動で振り分ける | ADR-001、ADR-002 | ISSUE-001 | Flow「ケース割り当て（Case_Triage）」、キュー7件、問い合わせ種類、判定理由 | No.1、P-01〜P-12 |
| R-02 | 優先度を自動で付ける | ADR-003 | - | Flow「ケース割り当て（Case_Triage）」 | No.1、P-01〜P-12 |
| R-03 | 判定できないものを人へ回す | ADR-002 | ISSUE-001 | Flow「ケース割り当て（Case_Triage）」、確認要否 | No.2、P-08〜P-12 |
| R-04 | エージェントが問い合わせを受け付ける | ADR-004、ADR-005、ADR-007 | ISSUE-001、ISSUE-002、ISSUE-003、ISSUE-004、ISSUE-005 | 問い合わせ受付エージェント、General FAQ、Escalation、データライブラリ、Create Case with Enhanced Data | No.3、No.4、No.5、P-13〜P-18 |
| R-05 | エージェントがケース状況を答える | ADR-004、ADR-005 | ISSUE-005 | Case Management、Get Case By Verified Case Number | No.6 |
| R-06 | 大口顧客の応答期限が近いケースにフラグを立てる | ADR-003、ADR-006 | - | 営業時間「平日9-18時」、エンタイトルメントプロセス「大口顧客サポート」、マイルストーン「初回返信」、Flow「エンタイトルメント自動紐づけ」、顧客ランク | No.7 |

## 受け入れ確認

模擬顧客によるデモと受け入れ確認を実施し、追加要件なしで完了した。デモ時の追加要望はR-06として実装した。
