// The emulated world's header model (Part 1): what the header reads at a moment of the scenario.
// Run: bun test tests/model
import { describe, expect, test } from 'bun:test';
import { makeEstate } from '../../shell/world/estate.mjs';
import { MOMENTS, SCENARIO } from '../../shell/world/scenario.mjs';
import { clockAt, headerAt, LEVELS } from '../../shell/world/header.mjs';

describe('estate', () => {
  test('is the same every time (seeded)', () => {
    expect(makeEstate()).toEqual(makeEstate());
  });
  test('has 415 monitored assets, a handful exposed to the internet', () => {
    const e = makeEstate();
    expect(e.assets.length).toBe(415);
    const exposed = e.assets.filter((a) => a.exposed).length;
    expect(exposed).toBeGreaterThanOrEqual(3);
    expect(exposed).toBeLessThanOrEqual(15);
  });
});

describe('header at the three moments', () => {
  const calm = headerAt(MOMENTS.calm);
  const developing = headerAt(MOMENTS.developing);
  const containing = headerAt(MOMENTS.containing);

  test('condition climbs the ladder: calm, engaged, containing', () => {
    expect(LEVELS).toHaveLength(5);
    expect(calm.level).toBe(0);
    expect(developing.level).toBe(3);
    expect(containing.level).toBe(4);
  });

  test('Artemis watches, then waits on the operator, then acts', () => {
    expect(calm.artemis.state).toBe('watching');
    expect(developing.artemis.state).toBe('waiting');
    expect(developing.waitingOnYou).toBe(1);
    expect(containing.artemis.state).toBe('acting');
    expect(containing.waitingOnYou).toBe(0);
  });

  test('her line says what she is on: the detection she reads, then her proposal', () => {
    const first = SCENARIO.events.find((e) => e.kind === 'detection');
    const reading = headerAt(first.at);
    expect(reading.artemis.state).toBe('thinking');
    expect(reading.artemis.line).toBe(first.text);
    expect(developing.artemis.line).toBe(SCENARIO.events.find((e) => e.act === 'propose').text);
  });

  test('readouts count what the world holds', () => {
    expect(calm.cases).toBe(2);
    expect(developing.cases).toBe(3); // the phishing case is open
    expect(developing.detections24h).toBeGreaterThan(calm.detections24h);
    expect(calm.exposure).toBe(makeEstate().assets.filter((a) => a.exposed).length);
    expect(calm.coverage.total).toBe(415);
    expect(calm.coverage.reporting).toBeLessThanOrEqual(415);
    expect(developing.identitiesAtRisk).toBeGreaterThan(calm.identitiesAtRisk);
  });

  test('the pulse is the last hour, with the detections marked where they happened', () => {
    expect(calm.pulse.values).toHaveLength(60);
    expect(calm.pulse.ticks.filter((t) => t.kind === 'detection')).toHaveLength(0);
    const ticks = developing.pulse.ticks.filter((t) => t.kind === 'detection');
    expect(ticks.length).toBeGreaterThanOrEqual(2);
    for (const t of ticks) {
      const at = MOMENTS.developing - 59 + t.i;
      expect(SCENARIO.events.some((e) => e.kind === 'detection' && e.at === at)).toBe(true);
    }
  });

  test('the machine reads its processor, memory and network', () => {
    for (const h of [calm, developing, containing]) {
      expect(h.sys.cpu).toBeGreaterThan(0);
      expect(h.sys.cpu).toBeLessThan(100);
      expect(h.sys.mem).toBeGreaterThan(0);
      expect(h.sys.mem).toBeLessThan(100);
      expect(h.sys.net.link).toBe('linked');
      expect(h.sys.net.up).toBeGreaterThan(0); // megabits a second
      expect(h.sys.net.down).toBeGreaterThan(h.sys.net.up);
    }
    // More comes in while the estate is loud than while it is calm.
    expect(headerAt(SCENARIO.events.find((e) => e.severity === 4).at + 1).sys.net.down).toBeGreaterThan(calm.sys.net.down);
  });

  test('the clock reads the same moment in another zone, the day with it', () => {
    expect(clockAt(MOMENTS.developing, 0)).toEqual(developing.clock);
    expect(clockAt(MOMENTS.developing, -300)).toEqual({ day: '13 DEC', hh: '05', mm: '21' }); // New York in winter
    expect(clockAt(MOMENTS.developing, 60)).toEqual({ day: '13 DEC', hh: '11', mm: '21' });
    expect(clockAt(2 * 60, -300)).toEqual({ day: '12 DEC', hh: '21', mm: '00' });
    expect(clockAt(23 * 60 + 30, 330)).toEqual({ day: '14 DEC', hh: '05', mm: '00' });
  });

  test('the watch and the clock follow the scenario time', () => {
    expect(developing.watch.minutes).toBe(MOMENTS.developing - SCENARIO.watch.startedAt);
    expect(developing.clock).toEqual({ day: SCENARIO.day, hh: '10', mm: '21' });
  });
});
