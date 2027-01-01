import { test, expect } from 'claude-code/testing'

import { isProtectedPush } from '../hooks/register'

test('deny と同じく master/main への push だけを拾う', () => {
  expect(isProtectedPush('git push origin master')).toBe(true)
  expect(isProtectedPush('git push -u origin main')).toBe(true)
  expect(isProtectedPush('cd /repo && git push origin master')).toBe(true)
  expect(isProtectedPush('git push origin feat/master-x')).toBe(false)
  expect(isProtectedPush('git push origin feat/x')).toBe(false)
  expect(isProtectedPush('git pull origin master')).toBe(false)
  expect(isProtectedPush('echo git push origin master')).toBe(false)
})

// 帯の下にいる他の plugin とエンジンの代わり。bang-copy はこれを自分の帯の下に残す
function engineBand(on: any) {
  on('ui.render', { component: 'AbovePrompt' }, async ($: any, e: any) => {
    const { Text } = $.ui.resolve(e)
    return h(Text, {}, 'beneath')
  })
}

const PROPS = { hasSurvey: false, isWorking: false, maxRows: 10, bodyColumns: 100, scroll: { offset: 0, bodyRows: 10 }, view: {} }

test('master への push で帯を出し、押すとコピーし、次のプロンプトで消える', async ($, on) => {
  const copied: string[] = []
  engineBand(on)
  on('session.surfaces', async () => ({ value: ['terminal'] }))
  on('tool.call', { tool: 'Bash' }, async () => ({ result: { stdout: '', stderr: '', interrupted: false } }))
  on('ui.copy', async (_, e) => {
    copied.push(e.text)
    return { value: { isCopied: true } }
  })
  on('prompt.submit', async (_, e) => ({ text: e.text }))

  await $.tool.call({ tool: 'Bash', tool_use_id: 't1', command: 'git push origin master' })
  for (const surface of ['terminal', 'desktop'] as const) {
    const ui = await $.ui.mount({ plugin: 'bang-copy', surface, component: 'AbovePrompt', props: PROPS })
    expect(await ui.find({ text: /! git push origin master/ })).toBeDefined()
    await ui.press({ key: 'copy' })
    expect(await ui.find({ text: /コピーしました/ })).toBeDefined()
    expect(await ui.find({ text: /beneath/ })).toBeDefined()
  }
  expect(copied).toEqual(['! git push origin master', '! git push origin master'])

  await $.prompt.submit({ text: 'やった' })
  const ui = await $.ui.mount({ plugin: 'bang-copy', surface: 'terminal', component: 'AbovePrompt', props: PROPS })
  expect(await ui.find({ text: /git push/ })).toBeUndefined()
})

test('コピーに失敗したら手で写すよう出す', async ($, on) => {
  engineBand(on)
  on('session.surfaces', async () => ({ value: ['terminal'] }))
  on('tool.call', { tool: 'Bash' }, async () => ({ result: { stdout: '', stderr: '', interrupted: false } }))
  on('ui.copy', async () => ({ value: { isCopied: false, reason: 'no-clipboard' } }))

  await $.tool.call({ tool: 'Bash', tool_use_id: 't1', command: 'git push -u origin main' })
  const ui = await $.ui.mount({ plugin: 'bang-copy', surface: 'terminal', component: 'AbovePrompt', props: PROPS })
  await ui.press({ key: 'copy' })
  expect(await ui.find({ text: /手で写して/ })).toBeDefined()
})

test('描画されない実行と、対象外の push では帯を出さない', async ($, on) => {
  let surfaces: string[] = []
  engineBand(on)
  on('session.surfaces', async () => ({ value: surfaces }))
  on('tool.call', { tool: 'Bash' }, async () => ({ result: { stdout: '', stderr: '', interrupted: false } }))

  await $.tool.call({ tool: 'Bash', tool_use_id: 't1', command: 'git push origin master' })
  surfaces = ['terminal']
  await $.tool.call({ tool: 'Bash', tool_use_id: 't2', command: 'git push origin feat/x' })
  const ui = await $.ui.mount({ plugin: 'bang-copy', surface: 'terminal', component: 'AbovePrompt', props: PROPS })
  expect(await ui.find({ text: /git push/ })).toBeUndefined()
})
