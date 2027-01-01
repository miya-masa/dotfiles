import { test, expect, mock } from 'claude-code/testing'

import { labelOf, parseGithub, parseGitlab, phaseOf } from '../hooks/register'

const TOOL = 'mcp__ci-watch__watch'

test('終端・手動待ち・待ちを分ける', () => {
  for (const s of ['success', 'failed', 'canceled', 'skipped']) expect(phaseOf(s)).toBe('done')
  expect(phaseOf('manual')).toBe('manual')
  for (const s of ['created', 'pending', 'running', 'scheduled']) expect(phaseOf(s)).toBe('wait')
})

test('GitLab は先頭の pipeline を読み、0 件は null', () => {
  expect(parseGitlab('[{"status":"running","web_url":"u1"},{"status":"failed","web_url":"u0"}]')).toEqual({ status: 'running', url: 'u1' })
  expect(parseGitlab('[]')).toBe(null)
  expect(() => parseGitlab('{"message":"404"}')).toThrow()
})

test('GitHub は pending > fail > cancel > 全 skip > success の順でまとめる', () => {
  const j = (...b: string[]) => JSON.stringify(b.map((bucket, i) => ({ bucket, link: `l${i}` })))
  expect(parseGithub(j('pass', 'pending', 'fail'))).toEqual({ status: 'running', url: 'l1' })
  expect(parseGithub(j('pass', 'fail'))).toEqual({ status: 'failed', url: 'l1' })
  expect(parseGithub(j('cancel', 'pass'))).toEqual({ status: 'canceled', url: 'l0' })
  expect(parseGithub(j('skipping', 'skipping'))).toEqual({ status: 'skipped', url: 'l0' })
  expect(parseGithub(j('pass', 'skipping'))).toEqual({ status: 'success', url: 'l0' })
  expect(parseGithub('[]')).toBe(null)
  expect(labelOf('gitlab-mr', 3)).toBe('!3')
  expect(labelOf('github-pr', 3)).toBe('#3')
})

function world(on: any, opts: { surfaces?: string[]; outputs: string[] }) {
  const clock = mock.clock(on)
  const submitted: string[] = []
  const toasts: string[] = []
  const runs: { argv: string[]; cwd?: string }[] = []
  on('session.start', async (_: any, e: any) => ({ cwd: e.cwd }))
  on('tool.register', async () => ({ value: { tool: TOOL } }))
  on('session.surfaces', async () => ({ value: opts.surfaces ?? ['terminal'] }))
  on('fs.stat', async (_: any, e: any) => ({ value: { kind: e.path === '/repo' ? 'dir' : 'file', size: 0, mtimeMs: 0, isLink: false } }))
  on('process.run', async (_: any, e: any) => {
    runs.push({ argv: e.argv, cwd: e.init?.cwd })
    const out = opts.outputs.shift() ?? 'ERR'
    return { value: out === 'ERR' ? { exitCode: 1, stdout: '', stderr: 'boom' } : { exitCode: 0, stdout: out, stderr: '' } }
  })
  on('prompt.submit', async (_: any, e: any) => {
    submitted.push(e.text)
    return { text: e.text }
  })
  on('ui.toast', async (_: any, e: any) => {
    toasts.push(e.text)
    return { value: undefined }
  })
  return { clock, submitted, toasts, runs }
}

const start = ($: any) => $.session.start({ cwd: '/repo', surface: 'terminal', isInteractive: true })
const watch = ($: any, input: Record<string, unknown>) => $.tool.call({ tool: TOOL, tool_use_id: 't1', ...input })

test('終わったら CI が終わりました を送り、それ以降は読まない', async ($, on) => {
  const w = world(on, { outputs: ['[{"status":"running","web_url":"u"}]', '[{"status":"failed","web_url":"https://ci/1"}]'] })
  await start($)
  const r = await watch($, { cwd: '/repo', kind: 'gitlab-mr', number: 12 })
  expect(r.deny).toBe(undefined)
  await w.clock.advance(60_000)
  expect(w.submitted).toEqual([])
  await w.clock.advance(60_000)
  expect(w.submitted).toEqual(['CI が終わりました: !12 failed https://ci/1'])
  expect(w.runs[0]).toEqual({ argv: ['glab', 'api', 'projects/:id/merge_requests/12/pipelines'], cwd: '/repo' })
  await w.clock.advance(60_000)
  expect(w.runs.length).toBe(2)
})

test('manual は手動実行待ちで止め、0 件は待ち続ける', async ($, on) => {
  const w = world(on, { outputs: ['[]', '[{"status":"manual","web_url":"m"}]'] })
  await start($)
  await watch($, { cwd: '/repo', kind: 'gitlab-mr', number: 5 })
  await w.clock.advance(60_000)
  expect(w.submitted).toEqual([])
  await w.clock.advance(60_000)
  expect(w.submitted).toEqual(['CI が手動実行待ちになったので見張りを止めました: !5 m'])
})

test('60 分を超えたら打ち切りを知らせる', async ($, on) => {
  const w = world(on, { outputs: Array(70).fill('[{"bucket":"pending","link":"u"}]') })
  await start($)
  await watch($, { cwd: '/repo', kind: 'github-pr', number: 7 })
  await w.clock.advance(61 * 60_000)
  expect(w.submitted).toEqual(['60 分を超えたので見張りを止めました: #7（/repo）'])
})

test('3 回続けて失敗したら toast だけで止める', async ($, on) => {
  const w = world(on, { outputs: ['ERR', 'ERR', 'ERR', '[{"status":"success","web_url":"u"}]'] })
  await start($)
  await watch($, { cwd: '/repo', kind: 'gitlab-mr', number: 9 })
  await w.clock.advance(4 * 60_000)
  expect(w.submitted).toEqual([])
  expect(w.toasts.length).toBe(1)
  expect(w.runs.length).toBe(3)
})

test('同時 3 件まで、同じ MR は上書きで数えない', async ($, on) => {
  world(on, { outputs: [] })
  await start($)
  for (const n of [1, 2, 3]) expect((await watch($, { cwd: '/repo', kind: 'gitlab-mr', number: n })).deny).toBe(undefined)
  expect((await watch($, { cwd: '/repo', kind: 'gitlab-mr', number: 3 })).deny).toBe(undefined)
  expect((await watch($, { cwd: '/repo', kind: 'gitlab-mr', number: 4 })).deny).toContain('3 件まで')
})

test('不正な入力・描画されない実行は断る', async ($, on) => {
  world(on, { surfaces: [], outputs: [] })
  await start($)
  expect((await watch($, { cwd: '/repo', kind: 'gitlab-mr', number: 0 })).deny).toContain('入力が不正')
  expect((await watch($, { cwd: '/repo', kind: 'bitbucket', number: 1 })).deny).toContain('入力が不正')
  expect((await watch($, { cwd: '/repo', kind: 'gitlab-mr', number: 1 })).deny).toContain('描画されない')
})

test('cwd がディレクトリでなければ断る', async ($, on) => {
  world(on, { outputs: [] })
  await start($)
  expect((await watch($, { cwd: '/nope', kind: 'gitlab-mr', number: 1 })).deny).toContain('ディレクトリではありません')
})

test('確認中に同じ MR を登録し直しても、新しい登録は残る', async ($, on) => {
  const clock = mock.clock(on)
  const submitted: string[] = []
  let calls = 0
  on('session.start', async (_: any, e: any) => ({ cwd: e.cwd }))
  on('tool.register', async () => ({ value: { tool: TOOL } }))
  on('session.surfaces', async () => ({ value: ['terminal'] }))
  on('fs.stat', async () => ({ value: { kind: 'dir', size: 0, mtimeMs: 0, isLink: false } }))
  on('process.run', async () => {
    if (++calls === 1) await clock.sleep(10_000) // 1 回目の確認は遅い
    return { value: { exitCode: 0, stdout: '[{"status":"failed","web_url":"old"}]', stderr: '' } }
  })
  on('prompt.submit', async (_: any, e: any) => {
    submitted.push(e.text)
    return { text: e.text }
  })
  await start($)
  await watch($, { cwd: '/repo', kind: 'gitlab-mr', number: 1 })
  await clock.advance(60_000) // 確認が始まり、glab を待っている
  await watch($, { cwd: '/repo', kind: 'gitlab-mr', number: 1 }) // その間に登録し直す
  await clock.advance(10_000) // 古い確認が終わる
  expect(submitted).toEqual([])
  await clock.advance(60_000) // 新しい登録で確認する
  expect(submitted).toEqual(['CI が終わりました: !1 failed old'])
})
