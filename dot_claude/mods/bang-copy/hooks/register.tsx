import { atom, read, update } from 'claude-code'
import type { Register } from 'claude-code'

import type { Pending } from '../types'

const pending = atom({ plugin: 'bang-copy', key: 'pending' } as const, null as Pending | null)

// settings の deny `git push * master*` / `git push * main*` と同じ一致。複合コマンドは区切りごとに見る
export function isProtectedPush(command: string): boolean {
  return command
    .split(/&&|\|\||;|\||\n/)
    .map(s => s.trim())
    .some(s => /^git push .* (master|main)/s.test(s))
}

export const register: Register = on => {
  on('tool.call', { tool: 'Bash' }, async ($, e, next) => {
    if (isProtectedPush(e.command) && (await $.session.surfaces()).length > 0) {
      await update($, pending, () => ({ command: e.command, copied: null }))
    }
    return next(e)
  }).catch(($, e, next) => next(e)) // 帯が壊れてもコマンドは止めない

  on('prompt.submit', async ($, e, next) => {
    if (await read($, pending)) await update($, pending, () => null)
    return next(e)
  }).catch(($, e, next) => next(e))

  on('ui.render', { component: 'AbovePrompt' }, async ($, e, next) => {
    const p = await read($, pending)
    if (!p || e.props.hasSurvey) return next(e)

    const { Box, Button, Text } = $.ui.resolve(e)
    const text = `! ${p.command}`
    const below = await next(e)
    return (
      <Box flexDirection="column">
        <Text>master/main への push は自分では実行できません。次の文面をプロンプトに貼って実行してください（ctrl+x Tab → c でコピー）</Text>
        <Box>
          <Text bold>{text} </Text>
          <Button
            key="copy"
            label="コピー"
            hotkey="c"
            onPress={async press => {
              const r = await $.ui.copy({ text, surface: press.surface })
              await update($, pending, q => (q && q.command === p.command ? { ...q, copied: r.isCopied } : q))
            }}
          />
        </Box>
        {p.copied === true && <Text dimColor>コピーしました</Text>}
        {p.copied === false && <Text color="warning">コピーできませんでした。上の文面を手で写してください</Text>}
        {below}
      </Box>
    )
  })
}
