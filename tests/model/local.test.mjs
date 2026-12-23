// The machine as a watch: a condition with its reasons, never a verdict of its own.
import { expect, test } from 'bun:test';
import { readFileSync } from 'node:fs';
import * as Machine from '../../shell/world/machine.mjs';
import * as Local from '../../shell/world/local.mjs';

const T0 = 1797370000;
const base = (over = {}) => {
  const s = Object.assign({
    time: T0, every: 2, self: 9,
    cpus: [{ busy: 10, total: 100 }, { busy: 5, total: 50 }, { busy: 5, total: 50 }],
    mem: { total: 8000000, available: 6000000, swapTotal: 0, swapFree: 0 }, memoryRead: true,
    net: [{ name: 'eth0', rx: 1000, tx: 1000 }], load: [0, 0, 0], uptime: 4000, uptimeRead: true,
    procs: [{ pid: 1, ppid: 0, comm: 'systemd', ticks: 1, pages: 100, threads: 1 }], owners: { 1: 'root' },
    listen: [{ proto: 'tcp', addr: '127.0.0.1', port: 631 }], doorsRead: true, servicesRead: true, peers: [],
    disks: [{ source: '/dev/sda2', type: 'ext4', size: 1e11, used: 3e10, mount: '/' }],
    sessions: [{ id: '1', user: 'op', seat: 'seat0', kind: 'user', tty: 'tty1' }], failed: [],
    identity: { host: 'lab', kernel: '6.18', os: 'NixOS 26.11 (Zokor)', firewall: 'active', user: 'op', page: 4096 },
    journal: { readable: true, minutes: { [Math.floor(T0 / 60)]: 12 }, errors: {}, refused: [], since: T0 - 7200 },
  }, over);
  return s;
};
const later = (s, by = 2) => Object.assign({}, s, { time: s.time + by, cpus: s.cpus.map(c => ({ busy: c.busy + 2, total: c.total + 40 })) });
function watch(over = {}, expected = [], now = T0 + 2) {
  const first = base(over);
  const state = Machine.step(Machine.step(Machine.empty(), first), later(first));
  return Local.watchAt(state, Machine.view(state), Machine.watch(state, now, true), expected, now);
}

test('a quiet machine is calm and says why it can say so', () => {
  const w = watch();
  expect(w.condition).toBe('calm');
  expect(w.reasons).toEqual([]);
  expect(w.sources.every(s => s.ok)).toBe(true);
  expect(w.line).toBe('Nothing reported needs you.');
  expect(w.pulse.values.length).toBe(60);
  expect(w.pulse.now).toBe(12);
  expect(w.watch.text).toBe('02:00');
});

test('a door open to the network is worth knowing until the operator expects it', () => {
  const listen = [{ proto: 'tcp', addr: '0.0.0.0', port: 22 }, { proto: 'udp', addr: 'fe80::1', port: 546 }];
  const w = watch({ listen });
  expect(w.condition).toBe('watch');
  expect(w.reasons.map(r => r.id)).toEqual(['door:tcp/22']);
  expect(w.reasons[0]).toMatchObject({ source: 'Listening sockets', step: 'sockets', expect: 'tcp/22' });
  expect(w.reasons[0].utc).toMatch(/^\d\d:\d\d:\d\d UTC$/);
  expect(w.doors).toBe(1);
  expect(watch({ listen }, ['tcp/22']).condition).toBe('calm');
  // Expecting one door does not silence another.
  expect(watch({ listen: listen.concat([{ proto: 'tcp', addr: '::', port: 8080 }]) }, ['tcp/22']).reasons.map(r => r.id)).toEqual(['door:tcp/8080']);
});

test('no open door is an answer, and silence is not', () => {
  const none = watch({ listen: [] });
  expect(none.condition).toBe('calm');
  expect(none.doors).toBe(0);
  const silent = watch({ listen: [], doorsRead: false });
  expect(silent.reasons.map(r => r.id)).toEqual(['gap:doors']);
  expect(silent.doors).toBe(null);
  // The same for the service manager: nothing heard is not nothing failed.
  expect(watch({ servicesRead: false }).reasons.map(r => r.id)).toEqual(['gap:services']);
});

test('the collector says which tools answered', () => {
  const text = (listen, failed) => ['@@ time', String(T0), '@@ listen', ...listen, '@@ failed', ...failed, '@@ end'].join('\n');
  const heard = Machine.parse(text(['@@ listen-read'], ['@@ failed-read']));
  expect([heard.doorsRead, heard.listen.length, heard.servicesRead, heard.failed.length]).toEqual([true, 0, true, 0]);
  const silent = Machine.parse(text([], []));
  expect([silent.doorsRead, silent.servicesRead]).toEqual([false, false]);
});

test('what needs the operator is an alert, and a machine never goes higher by itself', () => {
  for (const over of [
    { failed: ['nginx.service'] },
    { disks: [{ source: '/dev/sda2', type: 'ext4', size: 100, used: 95, mount: '/' }] },
    { identity: Object.assign({}, base().identity, { firewall: 'inactive' }) },
    { journal: Object.assign({}, base().journal, { refused: [0, 30, 60, 90, 120].map(n => T0 - n) }) },
  ]) {
    const w = watch(over);
    expect(w.condition).toBe('alert');
    expect(w.waitingOnYou).toBeGreaterThan(0);
    expect(w.level).toBeLessThanOrEqual(2);
  }
});

test('optical media and shares are not full disks', () => {
  const disks = [{ source: '/dev/sr0', type: 'iso9660', size: 100, used: 100, mount: '/iso' }, { source: '/dev/loop0', type: 'squashfs', size: 100, used: 100, mount: '/nix/.ro-store' }];
  expect(watch({ disks: base().disks.concat(disks) }).condition).toBe('calm');
});

test('one refused sign-in is noted once although several programs record it', () => {
  const w = watch({ journal: Object.assign({}, base().journal, { refused: [T0 - 600, T0 - 599, T0 - 598] }) });
  expect(w.refused).toBe(1);
  expect(w.condition).toBe('watch');
  expect(w.pulse.ticks.filter(t => t.kind === 'detection').length).toBe(1);
});

test('a source that says nothing is a gap, not a zero', () => {
  const w = watch({ journal: { readable: false, minutes: {}, errors: {}, refused: [], since: 0 } });
  expect(w.sources.find(s => s.id === 'journal').ok).toBe(false);
  expect(w.refused).toBe(null);
  expect(w.pulse.now).toBe(null);
  expect(w.reasons.map(r => r.id)).toContain('gap:journal');
  expect(w.condition).toBe('watch');
});

test('an old reading keeps no condition alive', () => {
  const w = watch({}, [], T0 + 60);
  expect(w.condition).toBe('unknown');
  expect(w.level).toBe(-1);
  expect(w.line).toBe('No current reading of this machine.');
});

test('the handover says what was seen, by what, when, and what was not', () => {
  const w = watch({ listen: [{ proto: 'tcp', addr: '0.0.0.0', port: 22 }], journal: { readable: false, minutes: {}, errors: {}, refused: [], since: 0 } });
  const text = Local.handover(w);
  expect(text).toContain('Condition    WATCH');
  expect(text).toContain('22/TCP');
  expect(text).toContain('Listening sockets');
  expect(text).toMatch(/Not observed\s+Journal/);
  expect(text).toContain('not proof that nothing happened');
  expect(text).not.toContain('undefined');
});

test('the collector sections for the journal are read', () => {
  const snap = Machine.parse(['@@ time', String(T0), '@@ every', '10', '@@ journal', 'readable yes', 'since ' + (T0 - 60), 'm 29956166 7', 'e 29956166 1', 'r ' + (T0 - 5)].join('\n'));
  expect(snap.every).toBe(10);
  expect(snap.journal).toEqual({ readable: true, since: T0 - 60, minutes: { 29956166: 7 }, errors: { 29956166: 1 }, refused: [T0 - 5] });
});

test('rates survive the slower pace under a window', () => {
  const first = base({ every: 10 });
  const state = Machine.step(Machine.step(Machine.empty(), first), later(first, 10));
  expect(state.valid.processor).toBe(true);
  expect(Machine.watch(state, T0 + 25, true).status).toBe('LOCAL');
  expect(Machine.watch(state, T0 + 60, true).status).toBe('STALE');
});

test('Start draws its suggestions and marks from the machine', () => {
  const w = watch({ listen: [{ proto: 'tcp', addr: '0.0.0.0', port: 22 }] });
  const s = Local.startFrom(w, ['kitty']);
  expect(s.suggestions.length).toBe(3);
  expect(s.suggestions[0]).toMatchObject({ tool: 'exposure', asks: false });
  expect(s.running).toEqual(['terminal']);
  expect(JSON.stringify(s)).not.toContain('CASE-');
});

test('world modules stay readable by QML', () => {
  for (const f of ['local', 'work', 'notices']) {
    const text = readFileSync(new URL('../../shell/world/' + f + '.mjs', import.meta.url), 'utf8');
    expect(text).not.toMatch(/\{\s*\.\.\./);
    expect(text).not.toContain('?.');
  }
});
