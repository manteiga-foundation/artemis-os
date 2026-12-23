// This machine, for the Glass. The collector (shell/collect.sh) prints what the kernel and the
// system's own tools say, a snapshot every two seconds; this file reads a snapshot into numbers
// (parse), carries them from one snapshot to the next (step: rates, shares, a short history) and
// says what the Glass draws (view). Pure: no file, no clock, no process is touched here, so the
// same snapshots always give the same screen and Bun can test every line of it. QML's engine
// reads this file too and knows no object spread: Object.assign is used instead.

/** Snapshots of history kept: two minutes at one every two seconds. */
export const HISTORY = 60;
// Three missed samples at the collector's own pace: two seconds in view, slower under a window.
const patience = (every) => 3 * Math.max(2, every || 2);
/** The radius of the hologram's island, in its own units. */
export const ISLAND = 300;

// ---------------------------------------------------------------- words for numbers

/** A rate of bytes a second, said in bits a second. */
export function rate(bytesPerSecond) {
  let v = Math.max(0, bytesPerSecond) * 8;
  let unit = 'b/s';
  for (const u of ['Kb/s', 'Mb/s', 'Gb/s']) {
    if (v < 1000) break;
    v /= 1000;
    unit = u;
  }
  return `${unit === 'b/s' || v >= 10 ? Math.round(v) : v.toFixed(1)} ${unit}`;
}

/** A size in bytes as a number of GB (binary), one decimal under a hundred. */
export function bytes(n) {
  const gb = n / 1073741824;
  return gb < 100 ? gb.toFixed(1) : String(Math.round(gb));
}

/** A span of seconds in its two largest units. */
export function span(seconds) {
  const s = Math.floor(seconds);
  if (s < 60) return `${s} S`;
  const m = Math.floor(s / 60);
  if (m < 60) return `${m} MIN`;
  const h = Math.floor(m / 60);
  if (h < 24) return `${h} H ${m % 60} MIN`;
  return `${Math.floor(h / 24)} D ${h % 24} H`;
}

/** A program's own name: Nix wraps a binary as `.name-wrapped`, and the kernel keeps 15 characters. */
export function tidy(comm) {
  if (!comm.startsWith('.')) return comm;
  const m = /^\.(.+?)-w(r(a(p(p(e(d)?)?)?)?)?)?$/.exec(comm);
  return m ? m[1] : comm.slice(1); // a long name is cut before the suffix shows
}

// ---------------------------------------------------------------- reading a snapshot

/** The collector's output cut into snapshots, each from "@@ time" to "@@ end". */
export function snapshots(text) {
  return text
    .split('@@ end')
    .map((t) => t.slice(Math.max(0, t.indexOf('@@ time'))))
    .filter((t) => t.startsWith('@@ time'));
}

function sections(text) {
  const out = {};
  let name = null;
  for (const line of text.split('\n')) {
    if (line.startsWith('@@ ')) {
      name = line.slice(3).trim();
      out[name] = [];
    } else if (name && line.trim() !== '') out[name].push(line);
  }
  return out;
}

/** "addr:port" as ss prints it: brackets round IPv6, a %interface after a link-local address. */
function endpoint(s) {
  const at = s.lastIndexOf(':');
  const addr = s.slice(0, at).replace(/%.*$/, '').replace(/^\[|\]$/g, '').replace(/%.*$/, '');
  return { addr, port: Number(s.slice(at + 1)) };
}

const fields = (line) => line.trim().split(/\s+/);

/** One snapshot's text as numbers. Sections it does not carry are left out. */
export function parse(text) {
  const s = sections(text);
  const snap = { time: Number((s.time || ['0'])[0]), self: Number((s.self || ['0'])[0]), every: Number((s.every || ['2'])[0]) || 2 };

  snap.cpus = (s.stat || []).map((line) => {
    const n = fields(line).slice(1).map(Number);
    const total = n.slice(0, 8).reduce((a, b) => a + b, 0); // guest time is already inside user
    return { busy: total - n[3] - n[4], total }; // idle and waiting on the disk are not work
  });

  const mem = {};
  for (const line of s.meminfo || []) mem[line.split(':')[0]] = Number(fields(line.split(':')[1])[0]);
  snap.mem = { total: mem.MemTotal || 0, available: mem.MemAvailable || 0, swapTotal: mem.SwapTotal || 0, swapFree: mem.SwapFree || 0 };

  snap.net = (s.net || [])
    .map((line) => {
      const [name, rest] = line.split(':');
      const n = fields(rest).map(Number);
      return { name: name.trim(), rx: n[0], tx: n[8] };
    })
    .filter((i) => i.name !== 'lo');

  snap.load = fields((s.load || ['0 0 0'])[0]).slice(0, 3).map(Number);
  snap.uptime = Math.floor(Number(fields((s.uptime || ['0'])[0])[0]));
  snap.memoryRead = Number.isFinite(mem.MemAvailable) && mem.MemAvailable >= 0 && mem.MemAvailable <= mem.MemTotal && mem.MemTotal > 0;
  snap.uptimeRead = !!(s.uptime && s.uptime.length && Number.isFinite(snap.uptime) && snap.uptime >= 0);

  // /proc/<pid>/stat: "pid (name) state ppid ...". The name may hold spaces and brackets.
  snap.procs = (s.procs || []).map((line) => {
    const open = line.indexOf('(');
    const close = line.lastIndexOf(')');
    const rest = fields(line.slice(close + 1));
    return { pid: Number(line.slice(0, open)), ppid: Number(rest[1]), comm: line.slice(open + 1, close), ticks: Number(rest[11]) + Number(rest[12]), pages: Number(rest[21]), threads: Number(rest[17]) };
  });
  snap.owners = {};
  for (const line of s.owners || []) {
    const [path, user] = fields(line);
    snap.owners[Number(path.slice(6))] = user;
  }

  snap.listen = (s.listen || []).map((line) => {
    const f = fields(line);
    return Object.assign({ proto: f[0] }, endpoint(f[4]));
  });
  // An empty list from a tool that answered is an answer; from one that did not, it is silence.
  snap.doorsRead = !!s['listen-read'];
  snap.peers = (s.peers || []).map((line) => {
    const f = fields(line);
    const [here, there] = [endpoint(f[f.length - 2]), endpoint(f[f.length - 1])];
    return { addr: here.addr, port: here.port, remote: there.addr, remotePort: there.port };
  });

  if (s.disks)
    snap.disks = s.disks.map((line) => {
      const f = fields(line);
      return { source: f[0], type: f[1], size: Number(f[2]), used: Number(f[3]), mount: f.slice(4).join(' ') };
    });
  if (s.sessions)
    snap.sessions = s.sessions.map((line) => {
      const f = fields(line);
      return { id: f[0], user: f[2], seat: f[3] === '-' ? '' : f[3], kind: f[5], tty: f[6] === '-' ? '' : f[6] };
    });
  if (s.failed) { snap.failed = s.failed.map((line) => fields(line)[0]); snap.servicesRead = !!s['failed-read']; }
  // The journal arrives already counted: entries and errors a minute (minutes since 1970), and the
  // moments of refused sign-ins. No message, name or address of a sender leaves the collector.
  if (s.journal) {
    const j = { readable: false, since: 0, minutes: {}, errors: {}, refused: [] };
    for (const line of s.journal) {
      const f = fields(line);
      if (f[0] === 'readable') j.readable = f[1] === 'yes';
      else if (f[0] === 'since') j.since = Number(f[1]) || 0;
      else if (f[0] === 'm') j.minutes[f[1]] = Number(f[2]);
      else if (f[0] === 'e') j.errors[f[1]] = Number(f[2]);
      else if (f[0] === 'r') j.refused.push(Number(f[1]));
    }
    snap.journal = j;
  }
  if (s.identity) {
    snap.identity = {};
    for (const line of s.identity) {
      const at = line.indexOf(' ');
      snap.identity[at < 0 ? line : line.slice(0, at)] = at < 0 ? '' : line.slice(at + 1);
    }
    snap.identity.page = Number(snap.identity.page) || 4096;
  }
  return snap;
}

// ---------------------------------------------------------------- from one snapshot to the next

/** Nothing known yet. */
export function empty() {
  return { n: 0, last: null, cores: [], total: 0, net: { name: '', down: 0, up: 0 }, procs: [], kernel: 0, mem: null, load: [0, 0, 0], uptime: 0, listen: [], doorsRead: false, peers: [], disks: [], sessions: [], failed: [], servicesRead: false, identity: null, journal: null, history: { total: [], cores: [], down: [], up: [] } };
}

const share = (now, before) => {
  const dt = now.total - before.total;
  return dt > 0 ? Math.min(100, Math.max(0, (100 * (now.busy - before.busy)) / dt)) : 0;
};
const pushed = (list, v) => list.concat([v]).slice(-HISTORY);

/** The state after one more snapshot. What the snapshot does not carry stays as it was. */
export function step(state, snap) {
  const prev = state.last;
  const next = Object.assign({}, state, { n: state.n + 1, last: { time: snap.time, every: snap.every, cpus: snap.cpus, net: snap.net, ticks: new Map(snap.procs.map((p) => [p.pid, p.ticks])) } });
  next.mem = snap.mem;
  next.load = snap.load;
  next.uptime = snap.uptime;
  next.listen = snap.listen;
  next.doorsRead = snap.doorsRead;
  next.peers = snap.peers;
  for (const slow of ['disks', 'sessions', 'failed', 'identity', 'journal']) if (snap[slow]) next[slow] = snap[slow];
  if (snap.failed) next.servicesRead = !!snap.servicesRead;

  const cores = snap.cpus.slice(1);
  const sameCores = prev && snap.cpus.length > 0 && prev.cpus.length === snap.cpus.length;
  next.cores = cores.map((c, i) => (sameCores ? share(c, prev.cpus[i + 1]) : 0));
  next.total = sameCores ? share(snap.cpus[0], prev.cpus[0]) : 0;

  const dt = prev ? snap.time - prev.time : 0;
  const sum = (list, key) => list.reduce((a, i) => a + i[key], 0);
  const flow = (key) => (dt > 0 ? Math.max(0, (sum(snap.net, key) - sum(prev.net, key)) / dt) : 0);
  next.net = { name: snap.net.map((i) => i.name).join(' '), down: flow('rx'), up: flow('tx') };
  const paired = dt > 0 && dt <= patience(Math.max(snap.every || 2, (prev && prev.every) || 2));
  next.valid = {
    memory: snap.memoryRead, uptime: snap.uptimeRead,
    processor: !!(paired && sameCores && snap.cpus[0].total > prev.cpus[0].total && snap.cpus[0].busy >= prev.cpus[0].busy && Number.isFinite(next.total)),
    network: !!(paired && snap.net.length && snap.net.length === prev.net.length && snap.net.every((n, i) => {
      const p = prev.net[i];
      return n.name === p.name && n.rx >= p.rx && n.tx >= p.tx && Number.isFinite(n.rx) && Number.isFinite(n.tx);
    })),
  };

  // A process's share of one core: the ticks it took over the ticks one core had.
  const perCore = sameCores && cores.length ? (snap.cpus[0].total - prev.cpus[0].total) / cores.length : 0;
  const page = (next.identity && next.identity.page) || 4096;
  // Not part of the picture: the collector with whatever it started, and the kernel's own threads.
  const hidden = new Set([snap.self]);
  for (let grew = true; grew; ) {
    grew = false;
    for (const p of snap.procs) if (hidden.has(p.ppid) && !hidden.has(p.pid)) grew = hidden.add(p.pid) && true;
  }
  const kernel = (p) => p.pid === 2 || p.ppid === 2;
  next.kernel = snap.procs.filter(kernel).length;
  next.procs = snap.procs
    .filter((p) => !kernel(p) && !hidden.has(p.pid))
    .map((p) => {
      const before = prev && prev.ticks.get(p.pid);
      const cpu = perCore > 0 && before !== undefined ? Math.max(0, (100 * (p.ticks - before)) / perCore) : 0;
      return { pid: p.pid, ppid: p.ppid, name: tidy(p.comm), cpu, mb: (p.pages * page) / 1048576, user: snap.owners[p.pid] || '', threads: p.threads };
    })
    .sort((a, b) => a.pid - b.pid);

  if (prev) {
    const h = state.history;
    next.history = { total: pushed(h.total, next.total), cores: pushed(h.cores, next.cores), down: pushed(h.down, next.net.down), up: pushed(h.up, next.net.up) };
  }
  return next;
}

export function watch(state, now, live) {
  const stamp = state.last && state.last.time;
  const known = Number.isFinite(stamp) && stamp > 0 && stamp < 8640000000000;
  const age = now - stamp;
  const status = !live ? 'PAUSED' : !known ? 'WAITING' : age >= 0 && age <= patience(state.last.every) ? 'LOCAL' : 'STALE';
  const utc = known ? new Date(stamp * 1000).toISOString().slice(11, 19) + ' UTC' : '';
  const valid = status === 'LOCAL' ? state.valid : {};
  const ram = valid.memory ? 1 - state.mem.available / state.mem.total : 0;
  const percent = (label, ok, fraction) => [label, ok ? Math.round(100 * fraction) + '%' : '—', ok ? fraction : null];
  return { status, utc, valid, rows: [
    percent('CPU', valid.processor, state.total / 100),
    percent('RAM', valid.memory, ram),
    ['NET', valid.network ? `↓${rate(state.net.down)} ↑${rate(state.net.up)}` : '—', valid.network ? Math.min(1, state.net.down / 12500000) : null],
  ] };
}

// ---------------------------------------------------------------- the hologram: the process tree as an island

const RINGS = [0, 0.3, 0.55, 0.76, 0.92];
const ring = (depth) => (depth < RINGS.length ? RINGS[depth] : Math.min(0.99, 0.92 + 0.02 * (depth - 4))) * ISLAND;
/** How high a process raises the ground, and how wide its hill is, by the memory it holds. */
const hill = (mb) => 9 * Math.sqrt(mb);
const reach = (mb) => 22 + 2.2 * Math.sqrt(mb);

/** The ground at a point: the sum of every process's hill. */
function ground(nodes, x, z) {
  let y = 0;
  for (const n of nodes) {
    const d2 = (x - n.x) * (x - n.x) + (z - n.z) * (z - n.z);
    const s = reach(n.mb);
    if (d2 < 16 * s * s) y += hill(n.mb) * Math.exp(-d2 / (2 * s * s));
  }
  return y;
}

/**
 * Where each process stands: a radial tree. The first process is the centre; each process it
 * started takes a slice of the circle as wide as the processes under it, and stands one ring
 * further out, inside the slice of the one that started it. So no relation crosses another, and
 * what belongs together stands together. The height is the ground under it.
 */
export function place(procs) {
  if (!procs.length) return [];
  const by = new Map(procs.map((p) => [p.pid, p]));
  const root = by.has(1) ? 1 : procs[0].pid;
  const kids = new Map(procs.map((p) => [p.pid, []]));
  for (const p of procs) if (p.pid !== root) kids.get(by.has(p.ppid) ? p.ppid : root).push(p.pid);
  const leaves = new Map();
  const count = (pid) => {
    const n = kids.get(pid).reduce((a, k) => a + count(k), 0) || 1;
    leaves.set(pid, n);
    return n;
  };
  count(root);

  const nodes = [];
  const put = (pid, parent, depth, from, to, nth, of) => {
    const p = by.get(pid);
    const mid = (from + to) / 2;
    // Many siblings on one ring: every other one steps out a little, so their names can be told apart.
    const r = depth === 0 ? 0 : ring(depth) + (of > 3 && nth % 2 ? 0.045 * ISLAND : 0);
    nodes.push({ pid, parent, name: p.name, depth, from, to, x: depth ? r * Math.sin(mid) : 0, z: depth ? r * Math.cos(mid) : 0, y: 0, mb: p.mb, cpu: p.cpu, user: p.user });
    let at = from;
    const list = kids.get(pid);
    list.forEach((k, i) => {
      const w = ((to - from) * leaves.get(k)) / leaves.get(pid);
      put(k, pid, depth + 1, at, at + w, i, list.length);
      at += w;
    });
  };
  put(root, 0, 0, 0, 2 * Math.PI, 0, 1);
  for (const n of nodes) n.y = ground(nodes, n.x, n.z);
  return nodes.sort((a, b) => a.pid - b.pid);
}

/**
 * The ground on a grid of `size` by `size` points over a square of half-width `extent`: the
 * island's relief. A point off the island is -1 and is not drawn. Under the hills lies a low dome
 * with a slight ripple, so the island is a surface even where little memory is held.
 */
export function relief(nodes, size) {
  const extent = 1.12 * ISLAND;
  const edge = 1.06 * ISLAND;
  const heights = new Array(size * size);
  for (let j = 0; j < size; j++)
    for (let i = 0; i < size; i++) {
      const x = -extent + (2 * extent * i) / (size - 1);
      const z = -extent + (2 * extent * j) / (size - 1);
      const r = Math.hypot(x, z);
      if (r > edge) {
        heights[j * size + i] = -1;
        continue;
      }
      const dome = 14 * (1 - (r / edge) * (r / edge)) + 3 * Math.sin(x / 37) * Math.cos(z / 29);
      const rim = Math.min(1, (edge - r) / (0.12 * ISLAND)); // the hills die away at the shore
      heights[j * size + i] = Math.max(0.5, dome + ground(nodes, x, z) * rim);
    }
  return { size, extent, heights };
}

// ---------------------------------------------------------------- what the Glass draws

const PSEUDO = new Set(['tmpfs', 'devtmpfs', 'efivarfs', 'overlay', 'squashfs', 'ramfs', 'proc', 'sysfs', 'devpts', 'cgroup2', 'bpf', 'tracefs', 'debugfs', 'securityfs', 'pstore', 'configfs', 'fusectl', 'hugetlbfs', 'mqueue', 'autofs', 'binfmt_misc', 'nsfs']);
// Read-only media are full by design; that is not a disk running out of room.
const SEALED = new Set(['iso9660', 'udf', 'erofs', 'squashfs']);
const isShare = (type) => /^(fuse\.|nfs|cifs|smb|9p|virtiofs|sshfs)/.test(type);
const WIDTH = { all: 0, address: 1, link: 2, local: 3 };
const REACH = { all: 'ALL INTERFACES', address: 'ONE ADDRESS', link: 'THIS LINK ONLY', local: 'THIS MACHINE ONLY' };
const KNOWN = { 22: 'SSH', 25: 'SMTP', 53: 'DNS', 67: 'DHCP', 68: 'DHCP', 80: 'HTTP', 123: 'NTP', 443: 'HTTPS', 546: 'DHCPV6', 631: 'PRINTING', 3389: 'RDP', 5353: 'MDNS', 5355: 'LLMNR', 5900: 'VNC', 8080: 'HTTP' };
const isLoop = (addr) => addr.startsWith('127.') || addr === '::1' || addr.startsWith('::ffff:127.');
function scopeOf(addr) {
  if (addr === '0.0.0.0' || addr === '::' || addr === '*') return 'all';
  if (isLoop(addr)) return 'local';
  if (/^fe80:/i.test(addr)) return 'link';
  return 'address';
}

/** The applications installed, as Start and the Glass list them: one for each program, by name. */
export function apps(entries) {
  const best = new Map();
  const better = (a, b) => Number(a.runInTerminal) - Number(b.runInTerminal) || Number(b.id === b.icon) - Number(a.id === a.icon) || a.id.length - b.id.length;
  for (const e of entries) {
    if (e.noDisplay) continue;
    const key = e.icon || e.id;
    if (!best.has(key) || better(e, best.get(key)) < 0) best.set(key, e);
  }
  return [...best.values()].sort((a, b) => a.name.toLowerCase().localeCompare(b.name.toLowerCase())).map((e) => ({ id: e.id, name: e.name, icon: e.icon, terminal: !!e.runInTerminal }));
}

// The wing has two rows of four. A large registry must not displace the
// terminal or imply a hit target for every desktop entry in Local Apps.
export function shortcuts(all) {
  const first = ['kitty', 'org.gnome.Nautilus', 'firefox', 'org.gnome.TextEditor',
    'thunderbird', 'writer', 'org.gnome.Calculator', 'btop'];
  const preferred = first.map(id => all.find(a => a.id === id)).filter(Boolean);
  return preferred.concat(all.filter(a => !first.includes(a.id))).slice(0, 8)
    .map(a => a.id === 'writer' ? Object.assign({}, a, { name: 'Writer' }) : a);
}

/**
 * What the operator can do to this machine from the Glass. Each is a command of the machine
 * itself, run as the operator; the ones that end the session are pressed twice.
 */
export const ACTIONS = [
  { id: 'capture', label: 'CAPTURE', icon: 'capture', about: 'Keep a picture of the screen in Pictures/Artemis', command: ['sh', '-c', 'mkdir -p "$HOME/Pictures/Artemis" && grim "$HOME/Pictures/Artemis/$(date +%Y%m%d-%H%M%S).png"'] },
  { id: 'journal', label: 'JOURNAL', icon: 'logs', about: "Follow the system's journal", command: ['kitty', '--title', 'Journal', 'journalctl', '-f'] },
  { id: 'monitor', label: 'PROCESSES', icon: 'monitor', about: 'Every process, live', command: ['kitty', '--title', 'Processes', 'htop'] },
  { id: 'sockets', label: 'CONNECTIONS', icon: 'connections', about: 'What listens and who is connected, live', command: ['kitty', '--title', 'Connections', 'watch', '-n', '2', 'ss', '-tunap'] },
  { id: 'signout', label: 'SIGN OUT', icon: 'signout', about: 'End this session', confirm: true, command: ['sh', '-c', 'loginctl terminate-session "$XDG_SESSION_ID"'] },
  { id: 'restart', label: 'RESTART', icon: 'restart', about: 'Restart the machine', confirm: true, command: ['systemctl', 'reboot'] },
  { id: 'shutdown', label: 'SHUT DOWN', icon: 'shutdown', about: 'Turn the machine off', confirm: true, command: ['systemctl', 'poweroff'] },
];

/** What the Glass draws of a state. */
export function view(state) {
  const ready = state.n > 0;
  const id = state.identity || {};
  const pct = (used, total) => (total > 0 ? (100 * used) / total : 0);

  const mem = state.mem || { total: 0, available: 0, swapTotal: 0, swapFree: 0 };
  const kb = 1024;
  const memory = { pct: pct(mem.total - mem.available, mem.total), text: `${bytes((mem.total - mem.available) * kb)} / ${bytes(mem.total * kb)} GB` };
  const swap = mem.swapTotal > 0 ? { pct: pct(mem.swapTotal - mem.swapFree, mem.swapTotal), text: `${bytes((mem.swapTotal - mem.swapFree) * kb)} / ${bytes(mem.swapTotal * kb)} GB` } : null;

  const storage = state.disks
    .filter((d) => !PSEUDO.has(d.type) && d.size > 0)
    .map((d) => ({ mount: d.mount, kind: isShare(d.type) ? 'share' : 'disk', sealed: SEALED.has(d.type), pct: pct(d.used, d.size), text: `${bytes(d.used)} / ${bytes(d.size)} GB` }))
    .sort((a, b) => Number(a.kind === 'share') - Number(b.kind === 'share') || a.mount.localeCompare(b.mount));

  // Doors: one per port and protocol, as wide as the widest address it listens on.
  const doorMap = new Map();
  for (const l of state.listen) {
    const key = `${l.proto}/${l.port}`;
    const scope = scopeOf(l.addr);
    const d = doorMap.get(key);
    if (!d) doorMap.set(key, { key, proto: l.proto.toUpperCase(), port: l.port, name: KNOWN[l.port] || '', scope, reach: REACH[scope], peers: 0 });
    else if (WIDTH[scope] < WIDTH[d.scope]) Object.assign(d, { scope, reach: REACH[scope] });
  }
  const peers = state.peers
    .filter((p) => !isLoop(p.remote))
    .map((p) => {
      const door = doorMap.has(`tcp/${p.port}`) ? `tcp/${p.port}` : '';
      if (door) doorMap.get(door).peers++;
      return { key: `${p.remote}:${p.remotePort}>${p.port}`, addr: p.remote, door, inbound: !!door, text: p.remote, note: door ? `IN THROUGH ${p.port}/TCP` : `OUT TO ${p.remotePort}/TCP` };
    });
  const doors = [...doorMap.values()].sort((a, b) => WIDTH[a.scope] - WIDTH[b.scope] || a.port - b.port);

  const sessions = state.sessions
    .filter((s) => s.kind === 'user')
    .map((s) => ({ user: s.user, where: s.seat ? 'AT THE MACHINE' : 'FROM ELSEWHERE', remote: !s.seat }))
    .sort((a, b) => Number(a.remote) - Number(b.remote));

  // What needs the operator. A healthy machine asks for nothing.
  const attention = [];
  for (const unit of state.failed) attention.push({ id: `failed:${unit}`, text: `${unit} failed` });
  const firewallLabel = id.firewall === 'active' ? 'ON' : id.firewall === 'inactive' ? 'OFF' : 'UNKNOWN';
  if (firewallLabel === 'OFF') attention.push({ id: 'firewall', text: 'The firewall is off' });
  for (const d of storage) if (d.kind === 'disk' && !d.sealed && d.pct >= 90) attention.push({ id: `full:${d.mount}`, text: `${d.mount} is ${Math.round(d.pct)}% full` });
  if (memory.pct >= 92) attention.push({ id: 'memory', text: 'Memory is nearly full' });

  const nodes = place(state.procs).map((n) => Object.assign({}, n, { kind: n.user === id.user ? 'yours' : 'system' }));
  const onMap = new Set(nodes.map((n) => n.pid));
  const links = nodes.filter((n) => onMap.has(n.parent)).map((n) => [n.parent, n.pid]);
  const busy = (p) => Math.round(p.cpu) * 1e6 + p.mb;
  const top = state.procs
    .slice()
    .sort((a, b) => busy(b) - busy(a))
    .slice(0, 5)
    .map((p) => ({ pid: p.pid, name: p.name, cpu: p.cpu, mb: p.mb, user: p.user, text: `${Math.round(p.cpu)}% // ${Math.round(p.mb)} MB // ${p.user.toUpperCase()}` }));

  // Doors stand on the rim, to the right; whoever came in through one stands behind it. Whoever
  // this machine reached out to stands to the left, joined to the shore.
  const rim = 1.16 * ISLAND;
  const beyond = 1.52 * ISLAND;
  const on = (r, a) => ({ x: r * Math.sin(a), z: r * Math.cos(a) });
  const holoDoors = doors.map((d, i) => {
    const a = Math.PI / 2 + (i - (doors.length - 1) / 2) * 0.42;
    return Object.assign({ key: d.key, scope: d.scope, a, y: 26 }, on(rim, a));
  });
  const behind = new Map();
  let out = 0;
  const holoPeers = peers.slice(0, 12).map((p) => {
    const door = holoDoors.find((d) => d.key === p.door);
    const nth = door ? behind.set(p.door, (behind.get(p.door) || 0) + 1).get(p.door) - 1 : out++;
    const a = door ? door.a + (nth % 2 ? -1 : 1) * Math.ceil(nth / 2) * 0.16 : -Math.PI / 2 + (nth % 2 ? -1 : 1) * Math.ceil(nth / 2) * 0.2;
    return Object.assign({ key: p.key, inbound: p.inbound, a, y: 40 }, on(beyond, a));
  });
  const beams = holoPeers.map((p, i) => ({ from: peers[i].door, to: p.key, inbound: p.inbound }));
  const callouts = top.slice(0, 3).map((p) => ({ kind: 'process', key: `pid:${p.pid}`, title: p.name.toUpperCase(), lines: [`${Math.round(p.cpu)}% OF A CORE`, `${Math.round(p.mb)} MB // ${p.user.toUpperCase()}`] }));
  for (const d of doors)
    if (d.scope === 'all' || d.scope === 'address')
      callouts.push({ kind: 'door', key: d.key, title: `${d.port}/${d.proto}${d.name ? ' ' + d.name : ''}`, lines: [d.reach, d.peers ? `${d.peers} CONNECTED` : 'NOBODY CONNECTED'] });
  for (const p of peers.slice(0, 4)) callouts.push({ kind: 'peer', key: p.key, title: p.text, lines: [p.note] });

  const generation = /(\d+)/.exec(id.generation || '');
  return {
    ready,
    identity: { host: (id.host || '').toUpperCase(), os: (id.os || '').replace(/\s*\(.*\)$/, ''), kernel: id.kernel || '', generation: generation ? `NIXOS GEN ${generation[1]}` : '', firewall: id.firewall || '', firewallLabel, user: id.user || '', uptime: span(state.uptime) },
    processor: { cores: state.cores, total: state.total, text: `${Math.round(state.total)}%`, load: state.load.map((v) => v.toFixed(2)).join('  '), history: state.history.total, coreHistory: state.history.cores },
    memory,
    swap,
    storage,
    network: { name: state.net.name, down: rate(state.net.down), up: rate(state.net.up), history: { down: state.history.down, up: state.history.up }, peak: state.history.down.concat(state.history.up).reduce((a, b) => Math.max(a, b), 1) },
    processes: { count: state.procs.length, kernel: state.kernel, top, nodes, links },
    doors,
    peers,
    sessions,
    attention,
    legend: [
      { key: 'system', label: 'SYSTEM', count: nodes.filter((n) => n.kind === 'system').length },
      { key: 'yours', label: 'YOURS', count: nodes.filter((n) => n.kind === 'yours').length },
      { key: 'door', label: 'DOORS', count: doors.length },
      { key: 'peer', label: 'CONNECTED', count: peers.length },
    ],
    hologram: { doors: holoDoors, peers: holoPeers, beams, callouts },
  };
}
