import { test, expect } from 'bun:test';
import { parse, snapshots, step, empty, view } from '../../shell/world/machine.mjs';
import { readFileSync } from 'node:fs';
import * as Dialogue from '../../shell/world/dialogue.mjs';

const samples = snapshots(readFileSync(new URL('./fixtures/machine.txt', import.meta.url), 'utf8'));
const machine = view(samples.reduce((s, t) => step(s, parse(t)), empty()));

test('turns retain the time of the local sample and refuse stale or missing evidence', () => {
  const source = { status: 'LOCAL', utc: '14:25:03 UTC', valid: { memory: true, processor: false, uptime: true } };
  const turn = Dialogue.begin('memory', machine, source);
  expect(turn.utc).toBe('14:25:03 UTC');
  expect(Dialogue.begin('processor', machine, source)).toBeNull();
  source.status = 'STALE';
  source.utc = '14:25:20 UTC';
  expect(Dialogue.begin('memory', machine, source)).toBeNull();
  expect(turn.utc).toBe('14:25:03 UTC');
});

test('a simulated turn carries a prompt, context, a tool round trip and a streamed answer from one snapshot', () => {
  const turn = Dialogue.begin('memory', machine);
  const at = ms => Dialogue.frame(turn, ms);
  expect(at(0).question).toContain('memory');
  expect([0, 2000, 4000, 6000, 8000, 10000].map(t => at(t).route)).toEqual([
    'prompt', 'context', 'query', 'result', 'reply', 'complete',
  ]);
  expect(at(6000).detail).toContain(machine.memory.text);
  expect(at(6000).answer).toBe('');
  expect(at(8000).answer.length).toBeGreaterThan(0);
  expect(at(10000).answer.startsWith(at(8000).answer)).toBe(true);
  expect(at(10000).answer.length).toBeGreaterThan(at(8000).answer.length);
  expect(at(10000).answer).toContain(machine.memory.text);
  expect(at(Dialogue.duration - 1).answer).toBe(at(10000).answer);
  expect(at(0)).toEqual(Dialogue.frame(Dialogue.begin('memory', machine), 0));
});

test('each question uses the matching local reading; no conversation before the first snapshot', () => {
  expect(Dialogue.begin('memory', view(empty()))).toBeNull();
  expect(Dialogue.topics).toEqual(['memory', 'processor', 'uptime']);
  const answers = [machine.memory.text, machine.processor.text, machine.identity.uptime];
  Dialogue.topics.forEach((topic, i) => {
    const turn = Dialogue.begin(topic, machine);
    expect(turn.topic).toBe(topic);
    expect(turn.answer).toContain(answers[i]);
    expect(turn.result).toContain(answers[i]);
    expect(turn.question).toEndWith('?');
    expect(turn.answer.length).toBeLessThan(60);
  });
  const cpu = Dialogue.begin('processor', machine);
  expect(Dialogue.frame(cpu, 11000).answer).toContain('when you asked');
  expect(Dialogue.begin('other', machine)).toBeNull();
});
