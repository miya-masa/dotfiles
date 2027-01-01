import type { Register } from 'claude-code'

const TOOL = 'mcp__ci-watch__watch'
const INTERVAL_MS = 60_000
const LIMIT_MS = 60 * 60_000
const MAX_ACTIVE = 3
const MAX_FAILURES = 3

export type Kind = 'gitlab-mr' | 'github-pr'
export type Phase = 'wait' | 'done' | 'manual'
export type Reading = { status: string; url: string } | null // null: パイプラインがまだ無い
type Watch = { key: string; cwd: string; kind: Kind; number: number; startedAt: number; failures: number }
type Watches = { byKey: Map<string, Watch>; isBusy: boolean }

// GitLab の pipeline status / GitHub の集約結果を、待つ・終わった・手動待ちに分ける
export function phaseOf(status: string): Phase {
  if (['success', 'failed', 'canceled', 'skipped'].includes(status)) return 'done'
  if (status === 'manual') return 'manual'
  return 'wait'
}

export function labelOf(kind: Kind, number: number): string {
  return kind === 'gitlab-mr' ? `!${number}` : `#${number}`
}

// glab api projects/:id/merge_requests/<n>/pipelines の出力。先頭が最新
export function parseGitlab(stdout: string): Reading {
  const list = JSON.parse(stdout) as { status: string; web_url: string }[]
  if (!Array.isArray(list)) throw new Error('not a list')
  const p = list[0]
  return p ? { status: p.status, url: p.web_url } : null
}

// gh pr checks <n> --json bucket,link の出力（bucket: pass / fail / pending / skipping / cancel）
export function parseGithub(stdout: string): Reading {
  const checks = JSON.parse(stdout) as { bucket: string; link: string }[]
  if (!Array.isArray(checks)) throw new Error('not a list')
  if (checks.length === 0) return null
  const has = (b: string) => checks.find(c => c.bucket === b)
  const pick = has('pending') ? 'pending' : has('fail') ? 'fail' : has('cancel') ? 'cancel' : null
  const status =
    pick === 'pending' ? 'running'
    : pick === 'fail' ? 'failed'
    : pick === 'cancel' ? 'canceled'
    : checks.every(c => c.bucket === 'skipping') ? 'skipped'
    : 'success'
  return { status, url: (pick ? has(pick)! : checks[0]!).link }
}

async function readCi($: any, w: Watch): Promise<Reading> {
  if (w.kind === 'gitlab-mr') {
    const r = await $.process.run(['glab', 'api', `projects/:id/merge_requests/${w.number}/pipelines`], { cwd: w.cwd })
    if (r.exitCode !== 0) throw new Error(r.stderr)
    return parseGitlab(r.stdout)
  }
  // gh pr checks は pending で 8、失敗ありで 1 を返すので、終了コードでなく出力で判断する
  const r = await $.process.run(['gh', 'pr', 'checks', String(w.number), '--json', 'bucket,link'], { cwd: w.cwd })
  if (/no checks reported/.test(r.stderr)) return null
  return parseGithub(r.stdout)
}

async function tick($: any, s: Watches) {
  if (s.isBusy) return
  s.isBusy = true
  const watches = s.byKey
  try {
    for (const w of [...watches.values()]) {
      if (watches.get(w.key) !== w) continue // この周期の途中で登録し直された
      const label = labelOf(w.kind, w.number)
      if ((await $.clock.now()) - w.startedAt > LIMIT_MS) {
        watches.delete(w.key)
        await $.prompt.submit({ text: `60 分を超えたので見張りを止めました: ${label}（${w.cwd}）` })
        continue
      }
      let reading: Reading
      try {
        reading = await readCi($, w)
        w.failures = 0
      } catch {
        if (watches.get(w.key) !== w) continue // 確認中に登録し直された
        if (++w.failures >= MAX_FAILURES) {
          watches.delete(w.key)
          $.ui.toast(`ci-watch: ${label} の CI 状態を ${MAX_FAILURES} 回続けて取れなかったので見張りを止めました`, { timeoutMs: 10_000 })
        }
        continue
      }
      if (watches.get(w.key) !== w || !reading) continue
      const phase = phaseOf(reading.status)
      if (phase === 'wait') continue
      watches.delete(w.key)
      await $.prompt.submit({
        text: phase === 'done'
          ? `CI が終わりました: ${label} ${reading.status} ${reading.url}`
          : `CI が手動実行待ちになったので見張りを止めました: ${label} ${reading.url}`,
      })
    }
  } finally {
    s.isBusy = false
  }
}

export const register: Register = on => {
  const s: Watches = { byKey: new Map(), isBusy: false }
  const watches = s.byKey

  on('session.start', async ($, e, next) => {
    await $.tool.register({
      name: 'watch',
      description:
        'GitLab MR / GitHub PR の CI を 60 秒ごとに見張り、終わったら（success / failed / canceled / skipped）「CI が終わりました」をプロンプトとして送ってセッションを起こす。' +
        'manual で止まったら「手動実行待ち」、60 分を超えたら打ち切りを知らせる。同じ MR は上書き、同時に 3 件まで。登録を断られたら自分でポーリングする。',
      inputSchema: {
        type: 'object',
        properties: {
          cwd: { type: 'string', description: 'MR/PR のリポジトリの作業ディレクトリ（絶対パス）' },
          kind: { type: 'string', enum: ['gitlab-mr', 'github-pr'] },
          number: { type: 'integer', minimum: 1, description: 'MR の iid / PR 番号' },
        },
        required: ['cwd', 'kind', 'number'],
      },
    })
    $.clock.every(INTERVAL_MS, () => void tick($, s).catch(() => {}))
    return next(e)
  })

  on('tool.call', { tool: TOOL }, async ($, e) => {
    const { cwd, kind, number } = e as unknown as { cwd: unknown; kind: unknown; number: unknown }
    if (typeof cwd !== 'string' || (kind !== 'gitlab-mr' && kind !== 'github-pr') || !Number.isInteger(number) || (number as number) < 1)
      return { deny: '入力が不正です: cwd は文字列、kind は gitlab-mr か github-pr、number は 1 以上の整数' }
    if ((await $.session.surfaces()).length === 0) return { deny: '描画されない実行では見張りを登録できません。自分でポーリングしてください。' }
    const st = await $.fs.stat(cwd).catch(() => null)
    if (!st || st.kind !== 'dir') return { deny: `cwd がディレクトリではありません: ${cwd}` }

    const key = `${cwd}\n${kind}\n${number}`
    if (!watches.has(key) && watches.size >= MAX_ACTIVE)
      return { deny: `見張りは同時に ${MAX_ACTIVE} 件までです（${[...watches.values()].map(w => labelOf(w.kind, w.number)).join(', ')}）` }

    watches.set(key, { key, cwd, kind, number: number as number, startedAt: await $.clock.now(), failures: 0 })
    return { result: `${labelOf(kind, number as number)} の CI を見張ります。終わったらプロンプトで知らせるので、ここでは待たずにターンを終えてください。` }
  }).catch(() => ({ deny: '見張りを登録できませんでした。自分でポーリングしてください。' }))
}
