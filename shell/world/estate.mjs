// The emulated estate: one fixture organisation (estate.example), the same every time.
// Plain ECMAScript so the shell (QML) imports it and Bun tests it (tests/model).

// mulberry32: a small seeded generator, integer arithmetic only (the same in every engine).
export function rng(seed) {
  let a = seed >>> 0;
  return function () {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

// A whole number in 0..n-1 from an integer, without a generator (noise that depends on the minute).
export function hash(i, n) {
  let t = (i + 0x9e3779b9) >>> 0;
  t = Math.imul(t ^ (t >>> 16), 0x85ebca6b);
  t = Math.imul(t ^ (t >>> 13), 0xc2b2ae35);
  return ((t ^ (t >>> 16)) >>> 0) % n;
}

function pad(n, width) {
  let s = String(n);
  while (s.length < width) s = '0' + s;
  return s;
}

const KINDS = [
  // kind, how many, id prefix, how many face the internet
  ['workstation', 168, 'WS', 0],
  ['server', 64, 'SRV', 1],
  ['service', 48, 'SVC', 6],
  ['identity', 96, 'ID', 0],
  ['cloud', 12, 'CLD', 2],
  ['network', 27, 'NET', 0],
];
const TEAMS = ['Finance', 'Engineering', 'Operations', 'People', 'Sales', 'Legal', 'Platform'];
const INITIALS = 'abcdefghjklmnoprstvw';
const SURNAMES = ['okafor', 'lind', 'moreau', 'tanaka', 'reyes', 'novak', 'haddad', 'silva', 'kowal', 'iyer', 'berg', 'castro'];
const SILENT = 3; // workstations whose sensor is not reporting

export function makeEstate() {
  const next = rng(1034);
  const assets = [];
  for (const [kind, count, prefix, exposedCount] of KINDS) {
    // The ones that face the internet: a seeded pick of distinct indexes.
    const exposed = [];
    while (exposed.length < exposedCount) {
      const i = Math.floor(next() * count);
      if (exposed.indexOf(i) < 0) exposed.push(i);
    }
    for (let i = 0; i < count; i++) {
      const id = prefix + '-' + pad(i + 1, 4);
      assets.push({
        id,
        kind,
        name: kind === 'identity'
          ? INITIALS[Math.floor(next() * INITIALS.length)] + '.' + SURNAMES[Math.floor(next() * SURNAMES.length)]
          : id.toLowerCase() + '.estate.example',
        team: TEAMS[Math.floor(next() * TEAMS.length)],
        criticality: 1 + Math.floor(next() * 4), // 1 low .. 4 the business stops without it
        exposed: exposed.indexOf(i) >= 0,
        reporting: true,
      });
    }
  }
  const stations = assets.filter((a) => a.kind === 'workstation');
  let silent = 0;
  while (silent < SILENT) {
    const a = stations[Math.floor(next() * stations.length)];
    // WS-0143 is in the scenario's cast and must be heard from.
    if (a.reporting && a.id !== 'WS-0143') {
      a.reporting = false;
      silent++;
    }
  }
  // The scenario's cast: the account by name, and its own machine in the same team.
  byId(assets, 'ID-0031').name = 'm.okafor';
  byId(assets, 'ID-0031').team = 'Finance';
  byId(assets, 'WS-0143').team = 'Finance';
  return { name: 'estate.example', assets };
}

export function byId(assets, id) {
  for (const a of assets) if (a.id === id) return a;
  return null;
}

// The estate's relations, each [from, to] as indexes into `assets`, pointing the way an intruder
// would travel: an identity uses a workstation, a workstation reaches servers, a server runs
// services, a service keeps data in a cloud account; network devices carry both sides. A
// generator of its own, so the assets above stay as they were.
export function makeLinks(estate) {
  const next = rng(2027);
  const of = {};
  estate.assets.forEach((a, i) => (of[a.kind] = of[a.kind] || []).push(i));
  const pick = (kind) => of[kind][Math.floor(next() * of[kind].length)];
  const at = (id) => estate.assets.findIndex((a) => a.id === id);
  const links = [];
  const seen = {};
  const add = (i, j) => {
    if (i === j || seen[i + ':' + j]) return;
    seen[i + ':' + j] = true;
    links.push([i, j]);
  };
  // The scenario's path: the account, its machine, the server it reached, the directory service.
  add(at('ID-0031'), at('WS-0143'));
  add(at('WS-0143'), at('SRV-0012'));
  add(at('SRV-0012'), at('SVC-0005'));
  for (const i of of.identity) {
    if (estate.assets[i].id !== 'ID-0031') add(i, pick('workstation'));
    if (next() < 0.25) add(i, pick('workstation'));
  }
  for (const i of of.workstation) {
    add(i, pick('server'));
    if (next() < 0.5) add(i, pick('server'));
  }
  for (const j of of.service) if (estate.assets[j].id !== 'SVC-0005') add(pick('server'), j);
  for (const j of of.cloud) {
    add(pick('service'), j);
    add(pick('service'), j);
  }
  for (const i of of.network) {
    add(pick('workstation'), i);
    add(pick('workstation'), i);
    add(i, pick('server'));
  }
  return links;
}
