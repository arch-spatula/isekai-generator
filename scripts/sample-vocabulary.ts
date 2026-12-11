/**
 * 장르 어휘 풀(`data/vocabulary/fantasy-ko.json`)에서 분류마다 몇 개씩 뽑아 차트 디렉터리의 `vocabulary-sample.txt`에 쓴다.
 * 같은 시드로 클래스만 더 많이 뽑아 gdd-writer가 읽는 `class-examples.txt`에도 쓰고,
 * 모험 사건 풀(`data/vocabulary/adventure-ko.json`)에서 뽑아 `adventure-examples.txt`에도 쓴다.
 * 같은 시드는 같은 결과를 낸다. 시드를 주지 않으면 새로 정하고 파일 머리에 남긴다.
 * 계약: docs/ADR/2026-11-28-gdd-namer.md, 클래스 예시는 docs/ADR/2026-12-09-class-from-role.md,
 * 모험 사건 예시는 docs/ADR/2026-12-10-gdd-content-from-adventure.md
 */
import { readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

export interface VocabularyPool { categories: Record<string, string[]> }

/** 32비트 시드로 0 이상 1 미만의 수를 차례로 내는 결정적 난수(mulberry32) */
function random(seed: number): () => number {
  let state = seed >>> 0
  return () => {
    state = (state + 0x6d2b79f5) >>> 0
    let t = state
    t = Math.imul(t ^ (t >>> 15), t | 1)
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61)
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296
  }
}

/** 분류마다 서로 다른 말을 `count`개씩 뽑는다. 분류의 말이 그보다 적으면 모두 쓴다. */
export function sampleVocabulary(pool: VocabularyPool, seed: number, count: number): Record<string, string[]> {
  const next = random(seed)
  const sample: Record<string, string[]> = {}
  for (const [category, words] of Object.entries(pool.categories)) {
    const left = [...words]
    const picked: string[] = []
    while (picked.length < count && left.length > 0) picked.push(left.splice(Math.floor(next() * left.length), 1)[0])
    sample[category] = picked
  }
  return sample
}

export function formatSample(sample: Record<string, string[]>, seed: number): string {
  const lines = [`# 장르 어휘 예시 (시드 ${seed})`, '']
  for (const [category, words] of Object.entries(sample)) lines.push(`${category}: ${words.join(', ')}`)
  return `${lines.join('\n')}\n`
}

export const CLASS_EXAMPLE_COUNT = 12

/** 풀의 클래스 분류에서만 `count`개를 뽑는다 */
export function sampleClasses(pool: VocabularyPool, seed: number, count: number): string[] {
  return sampleVocabulary({ categories: { 클래스: pool.categories['클래스'] ?? [] } }, seed, count)['클래스']
}

export function formatClassExamples(classes: string[], seed: number): string {
  return `# 판타지 RPG 클래스 예시 (시드 ${seed}, 고르지 않아도 된다)\n${classes.join(', ')}\n`
}

export const ADVENTURE_EXAMPLE_COUNT = 10

/** 모험 사건 풀의 모든 분류를 합쳐 `count`개를 뽑는다 */
export function sampleAdventures(pool: VocabularyPool, seed: number, count: number): string[] {
  return sampleVocabulary({ categories: { 모험: Object.values(pool.categories).flat() } }, seed, count)['모험']
}

export function formatAdventureExamples(events: string[], seed: number): string {
  return `# 판타지 모험 사건 예시 (시드 ${seed}, 고르지 않아도 된다)\n${events.join(', ')}\n`
}

if (import.meta.main) {
  const args = process.argv.slice(2)
  const option = (name: string) => args.find((arg) => arg.startsWith(`--${name}=`))?.split('=')[1]
  const dir = args.find((arg) => !arg.startsWith('--'))
  if (dir == null) {
    console.error('usage: bun scripts/sample-vocabulary.ts <차트 디렉터리> [--seed=<정수>] [--count=<정수>]')
    process.exit(1)
  }
  const seed = option('seed') != null ? Number(option('seed')) : Math.floor(Math.random() * 2 ** 31)
  const count = Number(option('count') ?? 4)
  const pool = JSON.parse(readFileSync(join(import.meta.dir, '..', 'data', 'vocabulary', 'fantasy-ko.json'), 'utf8')) as VocabularyPool
  writeFileSync(join(dir, 'vocabulary-sample.txt'), formatSample(sampleVocabulary(pool, seed, count), seed))
  writeFileSync(join(dir, 'class-examples.txt'), formatClassExamples(sampleClasses(pool, seed, CLASS_EXAMPLE_COUNT), seed))
  const adventures = JSON.parse(readFileSync(join(import.meta.dir, '..', 'data', 'vocabulary', 'adventure-ko.json'), 'utf8')) as VocabularyPool
  writeFileSync(join(dir, 'adventure-examples.txt'), formatAdventureExamples(sampleAdventures(adventures, seed, ADVENTURE_EXAMPLE_COUNT), seed))
}
