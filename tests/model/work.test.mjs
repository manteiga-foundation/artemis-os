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

test('turning the ring brings the next window forward and comes round', () => {
  const list = Work.open(all);
  expect(Work.turn(list, '0xb', 1)).toBe('0xc');
  expect(Work.turn(list, '0xa', 1)).toBe('0xb');
  expect(Work.turn(list, '0xb', -1)).toBe('0xa');
  expect(Work.turn(list, 'gone', 1)).toBe('0xb');
  expect(Work.turn([], '', 1)).toBe('');
});

test('a crowd keeps the most recent and says how many wait', () => {
  const many = Array.from({ length: 12 }, (_, i) => c('0x' + i, i));
  const list = Work.open(many);
  expect(list.length).toBe(12);
  expect(Work.shown(list, '0x0').length).toBe(Work.LIMIT);
  expect(Work.shown(list, '0x11').map(w => w.address)).toContain('0x11');
});
