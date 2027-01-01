# Codex Artifact Review Policy

reviewは差分の欠陥発見に必要な深さだけ行い、一般論による防御追加や依頼外の再設計を目的にしない。

model / effortは `~/.codex/pstack-codex.md` の「モデル」の表に従う。人数・lens・failure routeは以下だけを正本とする。

人の承認（merge の OK）は `~/.claude/rules/pstack.md` の「承認」に従う。承認はこのAI review matrixの人数・lens・Finding gateを免除しない。

## Canonical risk matrix

この節だけをreview tier、人数、role/model、lens、failure routeの正本とする。phase文書はこのmatrixを参照し、複製しない。判定inputは`artifact_kind, normalized_trigger_set, dependency_cone, active_ac_set`、outputは`tier, reviewer_count, role, model, lenses, scope, failure_route`とする。triggerは下記の順に正規化し、入力順や反復で結果を変えない。

tierの表示名は`minor=軽微`、`normal=通常`、`high/independent-risk=高リスク`とする。named `reviewer`のcanonical lens集合は **Completeness / Correctness / Robustness / Security / Contract / Product-fit / Simplicity / Spec compliance / Feasibility** とする。

1. **独立Risk trigger**: security/trust boundary、認証認可、課金、データ損失、破壊的migration、不可逆操作、複雑な並行/分散状態のうち、攻撃者視点またはfailure analysisを他lensへ統合すると独立性を損なうもの。`independent-risk`、fresh `gpt-6.3-astra` / `high` reviewer 2体、相互に重複しないlens。failureはstopまたはnarrow redispatch。
2. **その他high-risk trigger**: 公開API/wire format、永続データ/migration/後方互換性、複雑なretry/idempotency/transaction/cache、可用性、重大なfailure recovery、plan逸脱。`high`、fresh `gpt-6.3-astra` / `high` reviewer 1体、該当lens最大2つ。failureはstopまたはnarrow redispatch。
3. **minorの全条件**: 局所的、可逆、挙動と検証が明白、protected contract/security/状態/並行処理/永続データへ影響しない。`minor`。本番コード（テスト・docs以外）を変更した場合は fresh `gpt-6.2-sol` / `high` reviewer 1体、artifact別lens最大2つ。テスト・docsだけの変更はreviewer 0、Controller self-checkとfocused validation。
4. **上記以外**: `normal`、fresh `gpt-6.2-sol` / `high` reviewer 1体。artifact別lens最大2つ。failureはstopまたはnarrow redispatch。

triggerの有無またはminor全条件を一次証拠から判定できない場合はminorへ落とさず、必要な証拠を Main が調べ、独立した判断に実益があれば specialist を使う。品質や保護境界の未決を放置して完了しない。通常riskの独立reviewは品質と再現性を保つ既定gateであり、Sol reviewの後に定例のAstra reviewを追加せず、phase名を理由に同じsnapshotへtask reviewとfinal reviewを重複させない。

### Artifact lens

- **仕様brief**: Goal、Non-goals、Constraints、normative behavior、状態/境界/不変条件、acceptance criteria、compatibility、未決事項。
- **診断brief**: Expected/Actual、再現、first divergence、root cause、競合仮説の反証、impact、回帰test条件、fix constraints。
- **実行計画**: 推奨案の根拠、依存順、各completion criteria、protected contract、test、該当するrollout/migration/rollback/observability。
- **コード**: 要件と実在する入口、外部挙動、security、data integrity、compatibility、failure/recovery、concurrency/retry/idempotency、test gap、差分の複雑性。差分が変えた・足した外から見える語（エラーcodeと文言、環境変数、設定キー、出力のパス、外部サービス名、SQLの表と列）をrepo全体でgrepし、docs・ADR・CHANGELOG・配備の設定・CODEOWNERS・migrationと突き合わせる（同じ事柄は新しい記述に従う）。差分が新しく呼ぶ既存の関数の約束（nil・ゼロ値の条件、エラーの包み方、transactionの範囲、timeoutを誰が決めるか、残る共有の状態）。前の検査で「起きない」と結論する前に、その検査が呼ぶ時点のすべての経路（設定の読み直し、0・空の既定値、非同期の状態変化）で効くか。差分が入れた部品・修正・規約の同種箇所への行き渡り（部品が置き換えた処理の形、同じ値のリテラル、動機の不具合が起きうる他の入口でgrepし、部品が受ける値と同じ種類の入力を扱う箇所は差分が触っていないファイルも含めて探す。報告には新設・修正したもの、grepのパターン、当たった箇所、揃っているかの表を残す）。変更対象の外かは持ち主（CODEOWNERS、同期で置き換わる写し、vendor・生成コード）で決め、挙動を保つ内部の整理は範囲の外として扱わない。

artifact別の候補は、仕様brief=`Completeness / Product-fit / Simplicity / Security`、診断brief=`Correctness / Robustness`、実行計画=`Spec compliance / Feasibility / Simplicity`、コード=`Correctness / Robustness / Security / Contract / Simplicity`とする。1 reviewerあたり最大2 lensとし、独立Risk reviewer間ではlensを重複させない。

## Finding gate

最終コードレビューでは、維持すべき契約と合意した範囲、一貫性・可読性・保守性（コメントを含む）を確認する。この確認は単独 reviewer が担当し、複数なら Main が Security 専任以外の 1 体を指定する。reviewer の人数・レンズは matrix に従う。規約との不一致や具体的な読み違い・保守上の影響が根拠付きで示せる場合は、読者・保守者の利用場面も Finding の対象にする。今回の差分が招いたその違反は、範囲内で完了前に修正する。修正に未合意の判断が要る時は依頼者と合意する。

Findingは、変更範囲または直接の下流影響で、既存入口から到達可能なscenario、具体的impact、一次証拠、最小修正または検証方法が揃う場合だけ報告する。根拠不足は`未検証事項`へ分ける。

- **Critical**: security、データ損失/破損、重大な契約違反や可用性障害。完了前に修正する。
- **Important**: 到達可能なbug、回帰、重要なtest gap、failure recovery欠陥。完了前に修正する。
- **Follow-up**: 今回の差分に直接関係する具体的改善。non-blocking、最大3件、自動実装しない。

各Findingには損失の種類（`正しさ` = データ・契約・安全性・利用者に見える挙動が壊れる / `可用性・容量` = 共有資源〔DBのCPU・接続・ディスク、外部APIのレート〕の消費が、頻度×量でテナント数・データ量に比例して増える / `費用・手間だけ` = 料金・再実行・手動確認で回復できる）を添え、`費用・手間だけ`は回復手段を1行書く。`費用・手間だけ`のFindingの修正は、既定でspecのNon-goalsか運用注意に「扱わない」と1行書くこととし、branch/state/retryを足すのは運用や再実行で代われない理由を書ける場合だけとする。Importantでも同じで、これは修正の一形態なので完了前修正の規定と衝突しない。`可用性・容量`は「扱わない」にも見送りにもしない。DDL・API・設定を変えずに直せる（主キーのkeyset・まとめて読む・まとめて送る等）なら完了前に直し、変更が要るならユーザー判断に回す。範囲外を理由にする前に、範囲内の直し方を1つ探す。

表現の好み、formatter/lint対象、根拠のない仮説、pre-existing issue、依頼外の再設計はFindingにしない。ただし既存機構での代替（同じoutcomeをより小さい変更で得る案）、差分が足した重複・分岐・不要な実装を削る指摘、差分が入れた部品・修正・規約が差分の外の同種箇所に行き渡っていない指摘は「依頼外の再設計」に当たらず報告してよい（spec reviewではSimplicity lens、final reviewではSimplicity lensか一貫性確認の担当が見る。範囲の外の残りは箇所の一覧を添え、揃えるかはMainが決める。合意の記録で範囲の外と決めた箇所は報告しない）。差分と関係の無い既存の不揃いを揃える提案は報告しない。spec reviewのSimplicity lensが示す「specで扱わず運用・再実行に任せる」案も報告してよく、`file:line`の代わりに失うもの（費用・再実行の手間）と、データの正しさ・契約に影響しない根拠を添える。判断根拠は適用指示、一次仕様、production code/test、再現結果、実データ、一般的best practiceの順に置く。
