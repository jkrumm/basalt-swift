import { describe, expect, test } from 'bun:test'
import { join } from 'node:path'

const root = join(import.meta.dir, '..')

function run(command: string[]): { code: number; out: string } {
  const done = Bun.spawnSync(command, { cwd: root, stderr: 'pipe' })
  return { code: done.exitCode ?? 1, out: done.stdout.toString() }
}

const standard = join(import.meta.dir, 'node_modules/basalt-config/src/swift/cli.ts')
const found = run(['bun', standard, 'tool', 'swiftlint'])
if (found.code !== 0) throw new Error('the pinned SwiftLint could not be fetched')
const swiftlint = found.out.trim()

/** The rules the repo's config reports for one fixture, through the real binary. */
function lint(file: string): { code: number; rules: string[] } {
  const done = run([swiftlint, 'lint', '--strict', '--no-cache', '--quiet', '--reporter', 'json', file])
  const findings = JSON.parse(done.out) as { rule_id: string }[]
  return { code: done.code, rules: findings.map((finding) => finding.rule_id) }
}

// macOS takes seconds to start a binary the first time, as long as a test may run: pay that before any test.
lint('tools/lint/silent_write/Good.swift')

describe.each(['silent_write', 'raw_animation', 'yield_loop', 'unchecked_sendable'])('%s', (rule) => {
  test('passes the good fixture', () => {
    expect(lint(`tools/lint/${rule}/Good.swift`)).toEqual({ code: 0, rules: [] })
  })
  test('reports the bad fixture', () => {
    const { code, rules } = lint(`tools/lint/${rule}/Bad.swift`)
    expect(code).not.toBe(0)
    expect(rules).toEqual([rule])
  })
})
