// The Start panel's world (Part 2): the catalog, what Artemis suggests, search.
// Run: bun test tests/model
import { describe, expect, test } from 'bun:test';
import { readFileSync } from 'node:fs';
import { headerAt } from '../../shell/world/header.mjs';
import { MOMENTS } from '../../shell/world/scenario.mjs';
import { GROUPS, RECENT, byId, columns, search, startAt } from '../../shell/world/start.mjs';

const tools = GROUPS.flatMap((g) => g.sections.flatMap((s) => s.tools));

describe('catalog', () => {
  test('four groups: defense, offense, office work, the system', () => {
    expect(GROUPS.map((g) => g.id)).toEqual(['defense', 'offense', 'office', 'system']);
    for (const g of GROUPS) {
      expect(g.purpose.length).toBeGreaterThan(10);
      expect(g.count).toBe(g.sections.reduce((n, s) => n + s.tools.length, 0));
    }
  });

  test('every tool has a name, an engine and a line about it; ids are unique', () => {
    expect(new Set(tools.map((t) => t.id)).size).toBe(tools.length);
    for (const t of tools) {
      expect(t.name).toBe(t.name.toUpperCase());
      expect(t.engine.length).toBeGreaterThan(0);
      expect(t.about.length).toBeGreaterThan(8);
      expect(byId(t.id)).toBe(t);
      expect(GROUPS.find((g) => g.id === t.group).sections.find((s) => s.name === t.section).tools).toContain(t);
    }
  });

  test('a group reads as two columns: sections whole, in order, no column past 14 lines', () => {
    for (const g of GROUPS) {
      const cols = columns(g.id);
      expect(cols).toHaveLength(2);
      expect(cols.flat()).toEqual(g.sections);
      for (const col of cols) expect(col.reduce((n, s) => n + s.tools.length + 1, 0)).toBeLessThanOrEqual(14);
    }
  });

  test('every group, tool and control has an icon', () => {
    const icons = readFileSync(new URL('../../shell/Icons.js', import.meta.url), 'utf8');
    const keys = new Set([...icons.matchAll(/^ "([\w-]+)": \{/gm)].map((m) => m[1]));
    const wanted = [...GROUPS.map((g) => 'group-' + g.id), ...tools.map((t) => t.id), 'search', 'operator', 'lock', 'signout', 'restart', 'shutdown', 'artemis'];
    expect(wanted.filter((k) => !keys.has(k))).toEqual([]);
  });

  test('the recent tools are in the catalog', () => {
    for (const id of RECENT) expect(byId(id)).not.toBeNull();
  });
});

describe('what Artemis suggests', () => {
  const calm = startAt(MOMENTS.calm);
  const developing = startAt(MOMENTS.developing);
  const containing = startAt(MOMENTS.containing);

  test('always three tools of the catalog, each with its reason', () => {
    for (const s of [calm, developing, containing]) {
      expect(s.suggestions).toHaveLength(3);
      expect(new Set(s.suggestions.map((x) => x.tool)).size).toBe(3);
      for (const x of s.suggestions) {
        expect(byId(x.tool)).not.toBeNull();
        expect(x.reason.length).toBeGreaterThan(5);
      }
    }
  });

  test('on a calm estate: its posture, and nothing asks for the operator', () => {
    expect(calm.suggestions.map((x) => x.tool)).toEqual(['exposure', 'endpoints', 'cases']);
    expect(calm.suggestions.some((x) => x.asks)).toBe(false);
    expect(calm.suggestions[0].reason).toContain(String(headerAt(MOMENTS.calm).exposure));
  });

  test('while her proposal waits: containment first, asking; then the case', () => {
    expect(developing.suggestions[0]).toMatchObject({ tool: 'containment', asks: true });
    expect(developing.suggestions[1].tool).toBe('cases');
    expect(developing.suggestions[1].reason).toContain('CASE-0419');
    expect(developing.suggestions.filter((x) => x.asks)).toHaveLength(1);
  });

  test('once accepted: the case and the work that follows, nothing asking', () => {
    expect(containing.suggestions.map((x) => x.tool)).toEqual(['cases', 'hunt', 'timeline']);
    expect(containing.suggestions.some((x) => x.asks)).toBe(false);
  });

  test('badges carry the header\'s own counts; containment has one only while it waits', () => {
    expect(developing.badges.cases.text).toBe(String(headerAt(MOMENTS.developing).cases));
    expect(developing.badges.containment).toMatchObject({ text: '1', asks: true });
    expect(calm.badges.containment).toBeUndefined();
    expect(containing.badges.containment).toBeUndefined();
  });
});

describe('search', () => {
  test('nothing typed, nothing found', () => {
    expect(search('  ', MOMENTS.calm)).toMatchObject({ tools: [], assets: [], cases: [] });
  });

  test('a tool by the start of its name, by its engine, by words about it', () => {
    expect(search('pack', MOMENTS.calm).tools[0].id).toBe('packets');
    expect(search('Wireshark', MOMENTS.calm).tools[0].id).toBe('packets');
    expect(search('memory image', MOMENTS.calm).tools.map((t) => t.id)).toEqual(['memory']);
    expect(search('wire', MOMENTS.calm).tools.map((t) => t.id).slice(0, 2)).toEqual(['wireless', 'packets']);
  });

  test('a whole group by its name, seven tools at most', () => {
    const found = search('defense', MOMENTS.calm).tools;
    expect(found).toHaveLength(7);
    for (const t of found) expect(t.group).toBe('defense');
  });

  test('the estate and the cases too, what is in play first', () => {
    const found = search('okafor', MOMENTS.developing);
    expect(found.assets[0]).toMatchObject({ id: 'ID-0031', name: 'm.okafor' });
    expect(found.assets.length).toBeLessThanOrEqual(3);
    expect(found.cases.map((c) => c.id)).toEqual(['CASE-0419']);
    expect(search('okafor', MOMENTS.calm).cases).toEqual([]); // not opened yet
    expect(search('ws-0143', MOMENTS.calm).assets.map((a) => a.id)).toEqual(['WS-0143']);
  });
});
