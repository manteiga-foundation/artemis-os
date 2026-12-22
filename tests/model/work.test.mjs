// Open windows standing around the core: the last one used in front, older ones further back.
import { expect, test } from 'bun:test';
import * as Work from '../../shell/world/work.mjs';

const c = (address, focusHistoryID, extra = {}) => Object.assign({
  address, focusHistoryID, title: 'Window ' + address, class: 'kitty', mapped: true,
  workspace: { id: 1, name: '1' }, size: [1000, 600], tags: [],
}, extra);
const all = [
  c('0xa', 2), c('0xb', 0), c('0xc', 1, { workspace: { id: -98, name: 'special:minimized' }, tags: ['minimized-from-3'] }),
  c('0xd', 3, { title: 'Parallels Shared Clipboard', class: '', workspace: { id: -99, name: 'special:parallels' } }),
];

test('the order is the order of use and helpers stay out', () => {
  const list = Work.open(all);
  expect(list.map(w => w.address)).toEqual(['0xb', '0xc', '0xa']);
  expect(list[1]).toMatchObject({ held: true, from: 3, place: 'MINIMISED FROM 3' });
  expect(list[0].place).toBe('WORKSPACE 1');
});

test('a window larger than the screen is shown by the part that has a picture', () => {
  const [w] = Work.open([c('0xe', 0, { size: [1200, 500] })], [600, 600]);
  expect(w.size).toEqual([600, 500]);
  expect(w.whole).toEqual([2, 1]);
  expect(Work.open([c('0xe', 0)])[0].whole).toEqual([1, 1]);
});

test('one window stands in front, facing the operator', () => {
  const [p] = Work.ring(Work.open(all).slice(0, 1), 0, 1);
  expect(p.x).toBeCloseTo(0); expect(p.turn).toBeCloseTo(0); expect(p.scale).toBeCloseTo(1);
  expect(p.front).toBe(true);
});

test('further back is smaller, dimmer and higher, and stays on the glass', () => {
  for (let n = 2; n <= Work.LIMIT; n++) {
    const list = Array.from({ length: n }, (_, i) => c('0x' + i, i));
    const ring = Work.ring(Work.open(list), 0, 1);
    const front = ring.find(p => p.front);
    for (const p of ring) {
      expect(Math.abs(p.x) + p.w / 2).toBeLessThanOrEqual(Work.HALF);
      expect(p.scale).toBeLessThanOrEqual(front.scale);
      expect(p.y).toBeLessThanOrEqual(front.y);
      expect(p.light).toBeLessThanOrEqual(front.light);
    }
    // Two windows never hide one another completely.
    for (let i = 0; i < n; i++) for (let j = i + 1; j < n; j++) expect(Math.hypot(ring[i].x - ring[j].x, ring[i].y - ring[j].y)).toBeGreaterThan(24);
  }
});

test('the ring is balanced: every pane has its partner, the odd one out stands at the back', () => {
  for (let n = 2; n <= Work.LIMIT; n++) {
    const ring = Work.ring(Work.open(Array.from({ length: n }, (_, i) => c('0x' + i, i))), 0, 1);
    if (n === 2) continue; // one in front, one beside it
    const sum = ring.reduce((t, p) => t + p.x, 0);
    expect(Math.abs(sum)).toBeLessThan(1);
  }
});

test('no pane crosses the inner arcs of the bezel or its top ruler', () => {
  for (let n = 1; n <= Work.LIMIT; n++) for (let f = 0; f < n; f += 0.25) {
    for (const p of Work.ring(Work.open(Array.from({ length: n }, (_, i) => c('0x' + i, i))), f, 1)) {
      expect(Math.abs(p.x) + p.w / 2).toBeLessThanOrEqual(304);
      expect(p.y - p.h / 2).toBeGreaterThanOrEqual(-232);
    }
  }
});

test('turning the ring brings the next window forward and comes round', () => {
  const list = Work.open(all);
  expect(Work.turn(list, '0xb', 1)).toBe('0xc');
  expect(Work.turn(list, '0xa', 1)).toBe('0xb');
  expect(Work.turn(list, '0xb', -1)).toBe('0xa');
  expect(Work.turn(list, 'gone', 1)).toBe('0xb');
  expect(Work.turn([], '', 1)).toBe('');
});

test('the desktop opens on the work left standing, else on what the operator chose', () => {
  expect(Work.arrival(Work.open(all), 'desk')).toBe('work');
  // Put away is put away: a minimised window does not stand up by itself.
  expect(Work.arrival(Work.open([all[2]]), 'desk')).toBe('desk');
  expect(Work.arrival([], 'processes')).toBe('processes');
  // The figures of the machine are asked for; the desktop itself stays clear of them.
  expect(['desk', 'work'].map(Work.detailed)).toEqual([false, false]);
  expect(['processes', 'simulation'].map(Work.detailed)).toEqual([true, true]);
});

test('a crowd keeps the most recent and says how many wait', () => {
  const many = Array.from({ length: 12 }, (_, i) => c('0x' + i, i));
  const list = Work.open(many);
  expect(list.length).toBe(12);
  expect(Work.shown(list, '0x0').length).toBe(Work.LIMIT);
  expect(Work.shown(list, '0x11').map(w => w.address)).toContain('0x11');
});
