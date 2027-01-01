---
name: writing-gpt-prompts
description: OpenAI モデル向けの system / developer prompt、Skill、agent instruction を新規作成・改善する時に使う。一般的なコード編集には使わない。
---

# OpenAI 向け prompt 設計

目的、成功条件、固有の知識、守る境界を明確にする。既存のユーザー指示と文脈を優先し、分かっている内容を質問し直さない。一般的な問題解決手順や担当交代をモデルへ細かく再説明しない。

- 常設 instruction は repository-specific な context / constraints / pointers を中心にする。具体的な task に必要な Skill だけが適用される description を書く。
- 一つの root に複数の操作説明がある時は、選択条件と必要な境界を root に残し、操作時だけ使う reference / script へ案内する。ファイル数や文字数自体を目的にしない。
- 完了条件は実装、検証の実結果、起因する失敗の修正、再検証、AC と evidence の充足。固定した工程順・毎回の自己レビュー・形式的なテストを重複指示しない。
- 可逆な範囲内作業を継続できるようにし、production、外部副作用、credential / permission、破壊的・不可逆操作、未決の product / contract の認可は明確に残す。
- instruction の位置や XML / Markdown は読み手と API の契約に合わせる。役割、性格、出力欄など固定の全セクションを埋める必要はない。
- model / effort / API 仕様を変更する時はローカル設定を確認し、不足する最新情報だけ `openai-docs` と公式資料で確認する。prompt の記述だけで runtime 設定が変わったと報告しない。

変更は代表的な実タスク、境界を越える反例、途中の失敗を修正して完了するケースで評価する。速度や token の改善は、AC・evidence・review 品質を満たした同条件の実測結果から判断する。
