// The machine's own world: what the collector prints (shell/collect.sh) read into numbers, and
// what the Glass draws from them. The fixture is three real snapshots of the development VM, two
// seconds apart, names changed.
import { test, expect, describe } from 'bun:test';
import * as Machine from '../../shell/world/machine.mjs';
import { readFileSync, readdirSync } from 'node:fs';
import { parse, snapshots, step, empty, view, place, relief, apps, ACTIONS, HISTORY, ISLAND, rate, bytes, span, tidy } from '../../shell/world/machine.mjs';

const TEXT = readFileSync(new URL('./fixtures/machine.txt', import.meta.url), 'utf8');
const SNAPS = snapshots(TEXT);

test('SYS takes only current local samples and never turns a gap into an idle reading', () => {
  expect(Machine.watch).toBeFunction();
  const a = parse(SNAPS[0]), b = parse(SNAPS[1]);
  const first = step(empty(), a), next = step(first, b);
  const at = (state, time, live = true) => Machine.watch(state, time, live);
  const values = w => w.rows.map(r => r[1]);
  expect(at(empty(), a.time).status).toBe('WAITING');
  expect(values(at(first, a.time))).toEqual(['—', '17%', '—']);
  const fresh = at(next, b.time);
  expect(fresh.status).toBe('LOCAL');
  expect(fresh.utc).toBe(new Date(b.time * 1000).toISOString().slice(11, 19) + ' UTC');
  expect(fresh.rows[0][1]).toBe(view(next).processor.text);
  expect(fresh.rows[2][1]).toContain(rate(next.net.down));
  for (const gap of [at(next, b.time + 7), at(next, b.time - 1), at(next, b.time, false)]) {
    expect(values(gap)).toEqual(['—', '—', '—']);
    expect(gap.rows.every(r => r[2] === null)).toBe(true);
  }
  expect(at(next, b.time, false).status).toBe('PAUSED');
  const resumed = step(first, Object.assign({}, b, { time: b.time + 30 }));
  expect(values(at(resumed, resumed.last.time))[0]).toBe('—');
  const idle = step(first, Object.assign({}, b, { net: a.net }));
  expect(values(at(idle, b.time))[2]).toBe('↓0 b/s ↑0 b/s');
  const missing = step(first, parse(withSection(withSection(SNAPS[1], 'meminfo', 'MemTotal: 100 kB'), 'stat', '')));
  expect(values(at(missing, b.time)).slice(0, 2)).toEqual(['—', '—']);
  expect(values(at(step(missing, parse(SNAPS[2])), parse(SNAPS[2]).time))[0]).toBe('—');
});
const run = (snaps = SNAPS) => snaps.reduce((s, t) => step(s, parse(t)), empty());
/** A snapshot's text with one section replaced. */
const withSection = (text, name, body) => text.replace(new RegExp(`@@ ${name}\\n[^@]*`), `@@ ${name}\n${body}\n`);

describe('the world files load in the shell', () => {
  test("no spread but an array's: QML's engine reads these files and has no other", () => {
    for (const name of readdirSync(new URL('../../shell/world/', import.meta.url))) {
      const code = readFileSync(new URL('../../shell/world/' + name, import.meta.url), 'utf8').replace(/\/\/.*$/gm, '');
      expect([name, code.match(/(?<!\[)\.\.\./g)]).toEqual([name, null]);
    }
  });
});

describe('reading a snapshot', () => {
  const s = parse(SNAPS[0]);
  test('the fixture holds three snapshots, the first with what changes slowly', () => {
    expect(SNAPS.length).toBe(3);
    expect(parse(SNAPS[0]).identity.host).toBe('nixos');
    expect(parse(SNAPS[1]).identity).toBeUndefined();
  });
  test('processor: the whole and each core, busy and total ticks', () => {
    expect(s.cpus.length).toBe(5); // all, then four cores
    for (const c of s.cpus) expect(c.busy).toBeLessThan(c.total);
    expect(s.cpus[0].total).toBe(282556 + 6 + 287503 + 5778616 + 12604 + 182183 + 3296);
    expect(s.cpus[0].busy).toBe(s.cpus[0].total - 5778616 - 12604); // idle and waiting on the disk are not work
  });
  test('memory, network, load, uptime', () => {
    expect(s.mem).toEqual({ total: 10136600, available: 8435920, swapTotal: 0, swapFree: 0 });
    expect(s.net).toEqual([{ name: 'enp0s5', rx: 244954043, tx: 513517281 }]); // the loopback is not the network
    expect(s.load).toEqual([0.93, 0.9, 1.13]);
    expect(s.uptime).toBe(16581);
    expect(s.time).toBeCloseTo(1797206456.844, 3);
  });
  test('processes: every line of /proc, names with spaces and brackets included', () => {
    expect(s.procs.length).toBe(SNAPS[0].split('@@ procs\n')[1].split('@@')[0].trim().split('\n').length);
    const init = s.procs.find((p) => p.pid === 1);
    expect(init.ppid).toBe(0);
    expect(s.owners[1]).toBe('root');
    const odd = parse(withSection(SNAPS[0], 'procs', '77 (Web (Content) x) S 1 77 77 0 -1 0 0 0 0 0 30 12 0 0 20 0 5 0 100 0 2560 0')).procs[0];
    expect(odd).toMatchObject({ pid: 77, ppid: 1, comm: 'Web (Content) x', ticks: 42, pages: 2560, threads: 5 });
  });
  test('what listens and who is connected', () => {
    expect(s.listen).toEqual([
      { proto: 'udp', addr: 'fe80::6', port: 546 },
      { proto: 'tcp', addr: '0.0.0.0', port: 22 },
      { proto: 'tcp', addr: '::', port: 22 },
    ]);
    expect(s.peers).toEqual([{ addr: '192.0.2.6', port: 22, remote: '192.0.2.2', remotePort: 58433 }]);
  });
  test('what changes slowly: disks, sessions, failed units, identity', () => {
    expect(s.disks.find((d) => d.mount === '/')).toEqual({ source: '/dev/sda2', type: 'ext4', size: 66259066880, used: 8625827840, mount: '/' });
    expect(s.sessions.length).toBe(3);
    expect(s.failed).toEqual([]);
    expect(s.identity).toMatchObject({ host: 'nixos', kernel: '6.18.67', os: 'NixOS 26.11 (Zokor)', generation: 'system-6-link', firewall: 'active', user: 'operator', page: 4096 });
  });
});

describe('from one snapshot to the next', () => {
  const st = run();
  test('each core and the whole are a share of the time between two snapshots', () => {
    expect(st.cores.length).toBe(4);
    for (const c of st.cores) expect(c >= 0 && c <= 100).toBe(true);
    const [a, b] = [parse(SNAPS[1]).cpus[0], parse(SNAPS[2]).cpus[0]];
    expect(st.total).toBeCloseTo((100 * (b.busy - a.busy)) / (b.total - a.total), 6);
  });
  test('the network is bytes a second since the last snapshot', () => {
    const [a, b] = [parse(SNAPS[1]), parse(SNAPS[2])];
    expect(st.net.down).toBeCloseTo((b.net[0].rx - a.net[0].rx) / (b.time - a.time), 3);
    expect(st.net.up).toBeCloseTo((b.net[0].tx - a.net[0].tx) / (b.time - a.time), 3);
  });
  test('a process is charged the processor time it took since the last snapshot, as a share of one core', () => {
    const [a, b] = [parse(SNAPS[1]), parse(SNAPS[2])];
    const shell = st.procs.find((p) => p.name === 'quickshell');
    const ticks = (snap) => snap.procs.find((p) => p.pid === shell.pid).ticks;
    const perCore = (b.cpus[0].total - a.cpus[0].total) / 4;
    expect(shell.cpu).toBeCloseTo((100 * (ticks(b) - ticks(a))) / perCore, 6);
    expect(shell.mb).toBeCloseTo((parse(SNAPS[2]).procs.find((p) => p.pid === shell.pid).pages * 4096) / 1048576, 6);
    expect(shell.user).toBe('operator');
  });
  test('history keeps the last minutes and no more', () => {
    expect(st.history.total.length).toBe(2); // the first snapshot has nothing to compare with
    let long = empty();
    for (let i = 0; i < HISTORY + 20; i++) long = step(long, parse(SNAPS[i % 3].replace(/@@ time\n[\d.]+/, `@@ time\n${1000 + i * 2}`)));
    expect(long.history.total.length).toBe(HISTORY);
    expect(long.history.down.length).toBe(HISTORY);
    expect(long.history.cores.length).toBe(HISTORY);
  });
  test('what changes slowly is kept between the snapshots that carry it', () => {
    expect(st.identity.host).toBe('nixos');
    expect(st.disks.length).toBeGreaterThan(0);
  });
  test('the collector and what it starts are not part of the picture; kernel threads are counted, not drawn', () => {
    const self = parse(SNAPS[2]).self;
    expect(st.procs.some((p) => p.pid === self || p.ppid === self)).toBe(false);
    expect(st.procs.some((p) => p.ppid === 2 || p.pid === 2)).toBe(false);
    expect(st.kernel).toBe(parse(SNAPS[2]).procs.filter((p) => p.pid === 2 || p.ppid === 2).length);
    expect(st.kernel).toBeGreaterThan(40);
  });
  test('a wrapped program is called by its own name', () => {
    expect(tidy('.quickshell-wra')).toBe('quickshell');
    expect(tidy('.Hyprland-wrapp')).toBe('Hyprland');
    expect(tidy('systemd-journal')).toBe('systemd-journal');
    expect(tidy('.kitty-wrapped')).toBe('kitty');
    expect(tidy('.xdg-desktop-po')).toBe('xdg-desktop-po');
  });
});

describe('what the Glass draws', () => {
  const v = view(run());
  test('before the first snapshot there is nothing to draw, and it says so', () => {
    const none = view(empty());
    expect(none.ready).toBe(false);
    expect(none.processes.nodes).toEqual([]);
    expect(none.doors).toEqual([]);
    expect(none.attention).toEqual([]);
  });
  test('identity', () => {
    expect(v.ready).toBe(true);
    expect(v.identity).toMatchObject({ host: 'NIXOS', os: 'NixOS 26.11', kernel: '6.18.67', generation: 'NIXOS GEN 6', user: 'operator', uptime: '4 H 36 MIN' });
  });
  test('processor, memory, storage, network in words the instruments show', () => {
    expect(v.processor.cores.length).toBe(4);
    expect(v.processor.text).toMatch(/^\d+%$/);
    const last = parse(SNAPS[2]); // the instruments show the latest snapshot
    expect(v.processor.load).toBe(last.load.map((n) => n.toFixed(2)).join('  '));
    expect(v.memory).toMatchObject({ text: '1.6 / 9.7 GB' });
    expect(v.memory.pct).toBeCloseTo((100 * (last.mem.total - last.mem.available)) / last.mem.total, 6);
    expect(v.swap).toBeNull(); // this machine has none
    expect(v.storage.map((d) => d.mount)).toEqual(['/', '/boot', '/mnt/psf/SHARE_A', '/mnt/psf/SHARE_B']); // no tmpfs, no kernel filesystems
    expect(v.storage[0]).toMatchObject({ kind: 'disk', text: '8.0 / 61.7 GB' });
    expect(v.storage[2].kind).toBe('share');
    expect(v.network.name).toBe('enp0s5');
    expect(v.network.down).toMatch(/^\d+(\.\d)? (b|Kb|Mb|Gb)\/s$/);
  });
  test('doors: one per port and protocol, as wide as its widest address, named when the port is a known one', () => {
    expect(v.doors).toEqual([
      { key: 'tcp/22', proto: 'TCP', port: 22, name: 'SSH', scope: 'all', reach: 'ALL INTERFACES', peers: 1 },
      { key: 'udp/546', proto: 'UDP', port: 546, name: 'DHCPV6', scope: 'link', reach: 'THIS LINK ONLY', peers: 0 },
    ]);
  });
  test('peers: who is connected now, and whether they came in through a door', () => {
    expect(v.peers).toEqual([{ key: '192.0.2.2:58433>22', addr: '192.0.2.2', door: 'tcp/22', inbound: true, text: '192.0.2.2', note: 'IN THROUGH 22/TCP' }]);
    const out = view(run(SNAPS.map((t) => withSection(t, 'peers', '0 0 192.0.2.6:51234 198.51.100.34:443\n0 0 127.0.0.1:4000 127.0.0.1:51000'))));
    expect(out.peers).toEqual([{ key: '198.51.100.34:443>51234', addr: '198.51.100.34', door: '', inbound: false, text: '198.51.100.34', note: 'OUT TO 443/TCP' }]); // the machine talking to itself is no peer
  });
  test('sessions: who is signed in, at the machine or from elsewhere', () => {
    expect(v.sessions).toEqual([
      { user: 'operator', where: 'AT THE MACHINE', remote: false },
      { user: 'operator', where: 'FROM ELSEWHERE', remote: true },
    ]);
  });
  test('a healthy machine asks for nothing', () => {
    expect(v.attention).toEqual([]);
  });
  test('unavailable service status does not assert that the firewall is off', () => {
    for (const status of ['', 'unknown', 'activating']) {
      const local = view(run([SNAPS[0].replace('firewall active', 'firewall ' + status)]));
      expect(local.attention.some(a => a.id === 'firewall')).toBe(false);
      expect(local.identity.firewallLabel).toBe('UNKNOWN');
    }
    expect(v.identity.firewallLabel).toBe('ON');
  });
  test('what needs the operator: a failed unit, the firewall off, a disk nearly full', () => {
    const bad = SNAPS.slice();
    bad[0] = withSection(bad[0], 'failed', 'nginx.service loaded failed failed Web server');
    bad[0] = bad[0].replace('firewall active', 'firewall inactive').replace('66259066880   8625827840 /', '66259066880   62000000000 /');
    expect(view(run(bad)).attention.map((a) => a.text)).toEqual(['nginx.service failed', 'The firewall is off', '/ is 94% full']);
  });
  test('the busiest processes lead, by processor and then by memory', () => {
    expect(v.processes.count).toBe(run().procs.length);
    expect(v.processes.top.length).toBe(5);
    const key = (p) => Math.round(p.cpu) * 1e6 + p.mb;
    for (let i = 1; i < 5; i++) expect(key(v.processes.top[i - 1])).toBeGreaterThanOrEqual(key(v.processes.top[i]));
    expect(v.processes.top[0].text).toMatch(/^\d+% \/\/ \d+ MB \/\/ [A-Z]+$/);
  });
  test('the legend counts what the hologram shows', () => {
    const n = v.processes.nodes;
    expect(v.legend).toEqual([
      { key: 'system', label: 'SYSTEM', count: n.filter((p) => p.kind === 'system').length },
      { key: 'yours', label: 'YOURS', count: n.filter((p) => p.kind === 'yours').length },
      { key: 'door', label: 'DOORS', count: 2 },
      { key: 'peer', label: 'CONNECTED', count: 1 },
    ]);
    expect(v.legend[0].count + v.legend[1].count).toBe(n.length);
  });
});

describe('the hologram: the process tree as an island', () => {
  const st = run();
  const v = view(st);
  const nodes = v.processes.nodes;
  const by = new Map(nodes.map((n) => [n.pid, n]));
  test('every process drawn has a place on the island, the first process at its centre', () => {
    expect(nodes.length).toBe(st.procs.length);
    for (const n of nodes) expect(Math.hypot(n.x, n.z)).toBeLessThanOrEqual(ISLAND);
    expect(by.get(1)).toMatchObject({ x: 0, z: 0, depth: 0 });
  });
  test('a process stands further out than the one that started it, inside its slice', () => {
    for (const n of nodes) {
      const parent = by.get(n.parent);
      if (!parent) continue;
      expect(n.depth).toBe(parent.depth + 1);
      if (n.depth <= 4) expect(Math.hypot(n.x, n.z)).toBeGreaterThan(Math.hypot(parent.x, parent.z));
      if (parent.pid !== 1) {
        expect(n.from).toBeGreaterThanOrEqual(parent.from - 1e-9);
        expect(n.to).toBeLessThanOrEqual(parent.to + 1e-9);
      }
    }
  });
  test('slices of the same depth never overlap, so no relation crosses another', () => {
    for (let d = 1; d <= 3; d++) {
      const ring = nodes.filter((n) => n.depth === d).sort((a, b) => a.from - b.from);
      for (let i = 1; i < ring.length; i++) expect(ring[i].from).toBeGreaterThanOrEqual(ring[i - 1].to - 1e-9);
    }
  });
  test('relations join a process to the one that started it', () => {
    expect(v.processes.links.length).toBe(nodes.filter((n) => by.has(n.parent)).length);
    for (const [a, b] of v.processes.links) expect(by.get(b).parent).toBe(a);
  });
  test('the ground is the memory each process holds: a node stands on its own hill', () => {
    const big = nodes.reduce((a, b) => (b.mb > a.mb ? b : a));
    const small = nodes.reduce((a, b) => (b.mb < a.mb ? b : a));
    expect(big.y).toBeGreaterThan(small.y);
    expect(big.y).toBeGreaterThan(60);
    for (const n of nodes) expect(n.y).toBeGreaterThanOrEqual(0);
  });
  test('the relief is that ground on a grid, and nothing outside the island', () => {
    const G = 24;
    const r = relief(nodes, G);
    expect(r.heights.length).toBe(G * G);
    expect(r.extent).toBeGreaterThan(ISLAND);
    const at = (i, j) => r.heights[j * G + i];
    expect(at(0, 0)).toBe(-1); // a corner is off the island: not drawn
    expect(at(G / 2, G / 2)).toBeGreaterThan(0);
    expect(Math.max(...r.heights)).toBeGreaterThan(60);
  });
  test('the same snapshots give the same island', () => {
    expect(view(run()).processes.nodes).toEqual(nodes);
    expect(place(st.procs)).toEqual(place(st.procs));
  });
  test('doors stand on the rim and peers beyond them; a peer that came in stands behind its door', () => {
    const door = v.hologram.doors.find((d) => d.key === 'tcp/22');
    const peer = v.hologram.peers[0];
    expect(Math.hypot(door.x, door.z)).toBeGreaterThan(ISLAND);
    expect(Math.hypot(peer.x, peer.z)).toBeGreaterThan(Math.hypot(door.x, door.z));
    expect(v.hologram.beams).toEqual([{ from: 'tcp/22', to: peer.key, inbound: true }]);
  });
  test('callouts name the busiest processes and every door open to the network', () => {
    const c = v.hologram.callouts;
    expect(c.filter((x) => x.kind === 'process').length).toBe(3);
    expect(c.find((x) => x.kind === 'door')).toMatchObject({ key: 'tcp/22', title: '22/TCP SSH', lines: ['ALL INTERFACES', '1 CONNECTED'] });
    expect(c.some((x) => x.key === 'udp/546')).toBe(false); // not reachable from the network
  });
});

describe('applications and actions', () => {
  const found = [
    { id: 'kitty', name: 'kitty', icon: 'kitty', noDisplay: false, runInTerminal: false },
    { id: 'gvim', name: 'GVim', icon: 'gvim', noDisplay: false, runInTerminal: false },
    { id: 'vim', name: 'Vim', icon: 'gvim', noDisplay: false, runInTerminal: true },
    { id: 'htop', name: 'Htop', icon: 'htop', noDisplay: false, runInTerminal: true },
    { id: 'footclient', name: 'Foot Client', icon: 'foot', noDisplay: false, runInTerminal: false },
    { id: 'foot-server', name: 'Foot Server', icon: 'foot', noDisplay: false, runInTerminal: false },
    { id: 'foot', name: 'Foot', icon: 'foot', noDisplay: false, runInTerminal: false },
    { id: 'org.quickshell', name: 'Quickshell', icon: 'quickshell', noDisplay: true, runInTerminal: false },
  ];
  test('the applications installed, one for each program, by name', () => {
    expect(apps(found)).toEqual([
      { id: 'foot', name: 'Foot', icon: 'foot', terminal: false },
      { id: 'gvim', name: 'GVim', icon: 'gvim', terminal: false },
      { id: 'htop', name: 'Htop', icon: 'htop', terminal: true },
      { id: 'kitty', name: 'kitty', icon: 'kitty', terminal: false },
    ]);
  });
  test('the Glass reports only visible shortcuts and keeps the terminal reachable in a large registry', () => {
    expect(Machine.shortcuts).toBeFunction();
    const many = Array.from({ length: 15 }, (_, i) => ({ id: 'a' + i, name: 'A' + i, icon: 'a' + i }));
    const all = apps(many.concat(found));
    const shown = Machine.shortcuts(all);
    expect(shown).toHaveLength(8);
    expect(shown[0].id).toBe('kitty');
    expect(new Set(shown.map(a => a.id)).size).toBe(8);
    expect(Machine.shortcuts([])).toEqual([]);
    expect(all[0].id).not.toBe('kitty');
    const office = { id: 'writer', name: 'LibreOffice Writer' };
    expect(Machine.shortcuts([office])[0].name).toBe('Writer');
    expect(office.name).toBe('LibreOffice Writer');
  });
  test('every action is a command of the machine itself; the ones that end the session ask twice', () => {
    expect(new Set(ACTIONS.map((a) => a.id)).size).toBe(ACTIONS.length);
    for (const a of ACTIONS) {
      expect(Array.isArray(a.command) && a.command.length > 0).toBe(true);
      expect(a.label).toBe(a.label.toUpperCase());
      expect(typeof a.about).toBe('string');
    }
    expect(ACTIONS.filter((a) => a.confirm).map((a) => a.id)).toEqual(['signout', 'restart', 'shutdown']);
  });
});

describe('words for numbers', () => {
  test('a rate, in bits a second', () => {
    expect(rate(0)).toBe('0 b/s');
    expect(rate(100)).toBe('800 b/s');
    expect(rate(1500)).toBe('12 Kb/s');
    expect(rate(187500)).toBe('1.5 Mb/s');
    expect(rate(2e9)).toBe('16 Gb/s');
  });
  test('a size, and a span of time', () => {
    expect(bytes(8625827840)).toBe('8.0');
    expect(bytes(2000188149760)).toBe('1863');
    expect(span(59)).toBe('59 S');
    expect(span(16581)).toBe('4 H 36 MIN');
    expect(span(200000)).toBe('2 D 7 H');
  });
});
