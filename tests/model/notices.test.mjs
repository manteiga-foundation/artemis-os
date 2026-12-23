// What applications announce: short, plain, and forgotten when the session ends.
import { expect, test } from 'bun:test';
import * as Notices from '../../shell/world/notices.mjs';

const n = (id, over = {}) => Object.assign({ id, app: 'Mail', title: 'Three messages', body: '', urgency: 'normal', timeout: -1, at: 1000 }, over);

test('markup and control characters from a sender are never drawn', () => {
  expect(Notices.plain('<b>Hi</b> <img src="http://x/y.png"/> a&amp;b &lt;c&gt;\u0007\u202Eevil')).toBe('Hi a&b <c>evil');
  expect(Notices.plain('x'.repeat(900)).length).toBeLessThanOrEqual(Notices.LONGEST);
  expect(Notices.plain(undefined)).toBe('');
});

test('a notice leaves by itself, one that needs the operator stays', () => {
  let box = Notices.add(Notices.empty(), n(1), 1000);
  box = Notices.add(box, n(2, { urgency: 'critical' }), 1000);
  expect(Notices.standing(box, 1000 + 1000).map(x => x.id)).toEqual([2, 1]);
  expect(Notices.standing(box, 1000 + 60000).map(x => x.id)).toEqual([2]);
  expect(box.kept.length).toBe(2);
});

test('a sender can set the time within limits and replace its own notice', () => {
  let box = Notices.add(Notices.empty(), n(1, { timeout: 100 }), 0);
  expect(Notices.standing(box, Notices.SHORTEST - 1).length).toBe(1);
  box = Notices.add(box, n(1, { title: 'Four messages' }), 5000);
  expect(box.kept.length).toBe(1);
  expect(box.kept[0].title).toBe('Four messages');
  box = Notices.add(Notices.empty(), n(3, { timeout: 9e9 }), 0);
  expect(Notices.standing(box, Notices.LONGEST_STAY + 1).length).toBe(0);
});

test('quiet holds everything but what needs the operator', () => {
  let box = Notices.quiet(Notices.empty(), true);
  box = Notices.add(box, n(1), 0);
  box = Notices.add(box, n(2, { urgency: 'critical' }), 0);
  expect(Notices.standing(box, 10).map(x => x.id)).toEqual([2]);
  expect(box.unread).toBe(2);
  expect(Notices.read(box).unread).toBe(0);
});

test('what needs the operator is not pushed out by what does not', () => {
  let box = Notices.add(Notices.empty(), n(1, { urgency: 'critical' }), 0);
  for (let i = 2; i <= 90; i++) box = Notices.add(box, n(i), i);
  expect(box.kept.length).toBe(Notices.KEEP);
  expect(Notices.standing(box, 100).map(x => x.id)).toContain(1);
  // Answered, it is a line like any other.
  box = Notices.dismiss(box, 1);
  for (let i = 91; i <= 140; i++) box = Notices.add(box, n(i), i);
  expect(box.kept.some(x => x.id === 1)).toBe(false);
  // A sender that calls everything critical does not grow the list either.
  for (let i = 200; i <= 300; i++) box = Notices.add(box, n(i, { urgency: 'critical' }), i);
  expect(box.kept.length).toBe(Notices.KEEP);
  expect(box.kept[0].id).toBe(300);
});

test('the stack is short, the list bounded, and both can be emptied', () => {
  let box = Notices.empty();
  for (let i = 1; i <= 80; i++) box = Notices.add(box, n(i, { at: i }), i);
  expect(Notices.standing(box, 81).length).toBe(Notices.STACK);
  expect(Notices.waiting(box, 81)).toBeGreaterThan(0);
  expect(box.kept.length).toBe(Notices.KEEP);
  expect(Notices.remove(box, 80).kept.some(x => x.id === 80)).toBe(false);
  expect(Notices.clear(box).kept).toEqual([]);
});
