import { expect, test } from 'bun:test'
import { readFileSync } from 'node:fs'
import { join } from 'node:path'

import { formatSample, sampleVocabulary, type VocabularyPool } from './sample-vocabulary.ts'

// 요구(#131): 실행마다 분류별로 몇 개씩 뽑되, 같은 시드는 같은 결과를 내서 비교 실험을 재현할 수 있어야 한다.
const pool: VocabularyPool = { categories: { 클래스: ['가', '나', '다', '라', '마', '바'], 자원: ['하나', '둘'] } }

test('the same seed gives the same sample and the words come from each category without repeats', () => {
  const sample = sampleVocabulary(pool, 7, 3)
  expect(sampleVocabulary(pool, 7, 3)).toEqual(sample)
  expect(sample.클래스).toHaveLength(3)
  expect(new Set(sample.클래스).size).toBe(3)
  for (const word of sample.클래스) expect(pool.categories.클래스).toContain(word)
})

test('different seeds can give different samples', () => {
  const seen = new Set([1, 2, 3, 4, 5].map((seed) => sampleVocabulary(pool, seed, 3).클래스.join()))
  expect(seen.size).toBeGreaterThan(1)
})

test('a category with fewer words than the count gives all of its words', () => {
  expect(sampleVocabulary(pool, 7, 3).자원.sort()).toEqual(['둘', '하나'])
})

test('the file records the seed and one line per category', () => {
  expect(formatSample({ 클래스: ['가', '나'], 자원: ['하나'] }, 42)).toBe('# 장르 어휘 예시 (시드 42)\n\n클래스: 가, 나\n자원: 하나\n')
})

test('the repository pool has no duplicate words within a category', () => {
  const repo = JSON.parse(readFileSync(join(import.meta.dir, '..', 'data', 'vocabulary', 'fantasy-ko.json'), 'utf8')) as VocabularyPool
  for (const words of Object.values(repo.categories)) expect(new Set(words).size).toBe(words.length)
})
