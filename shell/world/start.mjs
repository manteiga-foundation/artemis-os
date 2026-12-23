// The Start panel's world: the catalog of tools by group and section, what Artemis suggests at a
// minute of the scenario, and a search across the tools, the estate and the cases.
// A tool is named by what it does; the engine under it is the second word.
import { makeEstate } from './estate.mjs';
import { headerAt } from './header.mjs';
import { SCENARIO } from './scenario.mjs';

function t(id, name, engine, about) {
  return { id, name, engine, about };
}

export const GROUPS = [
  {
    id: 'defense',
    name: 'DEFENSE',
    purpose: 'Watch the estate, investigate, respond, keep its posture',
    sections: [
      { name: 'WATCH', tools: [
        t('signals', 'SIGNALS', 'Journal', 'What this machine records, as it happens'),
        t('detections', 'DETECTIONS', 'Sigma', 'Check detection rules and run them over event logs'),
        t('network', 'NETWORK', 'Sniffnet', "This machine's traffic by host and service, live"),
        t('endpoints', 'ENDPOINTS', 'osquery', 'Ask this machine a question'),
        t('intel', 'INTEL', 'MISP', 'What is known about current threats'),
      ] },
      { name: 'INVESTIGATE', tools: [
        t('hunt', 'HUNT', 'YARA-X', 'Look for a pattern in files'),
        t('timeline', 'TIMELINE', 'Timesketch', 'Events from many sources on one line of time'),
        t('packets', 'PACKETS', 'Wireshark', 'Capture and read network traffic'),
        t('memory', 'MEMORY', 'Volatility', 'Read the memory image of a machine'),
        t('disk', 'DISK', 'Sleuth Kit', 'Read the image of a disk'),
        t('specimens', 'SPECIMENS', 'CAPE', 'Run a suspicious file in isolation and watch it'),
        t('reverse', 'REVERSE', 'Rizin', 'Take a program apart'),
      ] },
      { name: 'RESPOND', tools: [
        t('cases', 'CASES', 'DFIR-IRIS', 'Incidents under work, their trails and evidence'),
        t('playbooks', 'PLAYBOOKS', 'Shuffle', 'Checklists for known situations'),
        t('containment', 'CONTAINMENT', 'Artemis', 'Isolate, sign out, block: previewed, then committed'),
        t('evidence', 'EVIDENCE', 'Locker', 'What was collected, sealed and signed'),
      ] },
      { name: 'POSTURE', tools: [
        t('exposure', 'EXPOSURE', 'Watch', 'What this machine shows to the network, and what needs you'),
        t('weaknesses', 'WEAKNESSES', 'vulnix', 'Installed packages with published vulnerabilities'),
        t('identities', 'IDENTITIES', 'BloodHound', 'Who can reach what, and through whom'),
        t('cloud', 'CLOUD', 'Prowler', 'Cloud accounts against their baselines'),
        t('baselines', 'BASELINES', 'Lynis', "Review this machine's hardening"),
      ] },
    ],
  },
  {
    id: 'offense',
    name: 'OFFENSE',
    purpose: "Authorised tests of the estate's own defences, inside an engagement",
    sections: [
      { name: 'DISCOVER', tools: [
        t('hosts', 'HOSTS', 'Nmap', 'What answers on a network, and with what'),
        t('names', 'NAMES', 'Amass', 'The names and addresses that belong to the estate'),
      ] },
      { name: 'WEB', tools: [
        t('console', 'WEB CONSOLE', 'Artemis console', "A web application's pages, flows and traffic"),
        t('webchecks', 'WEB CHECKS', 'Nuclei', 'Known weaknesses in web services'),
        t('content', 'CONTENT', 'ffuf', 'Pages and files a site does not link to'),
      ] },
      { name: 'IDENTITY', tools: [
        t('paths', 'PATHS', 'BloodHound', "Routes from one account to the directory's keys"),
        t('protocols', 'PROTOCOLS', 'Impacket', "Speak the directory's own protocols"),
        t('sweep', 'SWEEP', 'NetExec', 'One credential against many machines'),
        t('passwords', 'PASSWORD AUDIT', 'John', 'How long passwords would hold'),
      ] },
      { name: 'PROVE', tools: [
        t('validate', 'VALIDATE', 'Metasploit', 'Prove that a weakness can be used'),
        t('emulate', 'EMULATE', 'Sliver', 'Act as a known adversary does, to test detection'),
        t('wireless', 'WIRELESS', 'Aircrack-ng', "The estate's radio networks"),
        t('exercise', 'PHISHING EXERCISE', 'Gophish', 'Send a practice message, count who reports it'),
      ] },
      { name: 'REPORT', tools: [
        t('findings', 'FINDINGS', 'Artemis', 'What was found, each with its evidence'),
        t('report', 'REPORT', 'Writer', "The engagement's report"),
      ] },
    ],
  },
  {
    id: 'office',
    name: 'OFFICE',
    purpose: 'Mail, documents and the rest of the working day',
    sections: [
      { name: 'COMMUNICATE', tools: [
        t('mail', 'MAIL', 'Thunderbird', 'Messages in and out'),
        t('calendar', 'CALENDAR', 'GNOME Calendar', 'The days ahead'),
        t('messages', 'MESSAGES', 'Element', "The team's rooms"),
        t('meetings', 'MEETINGS', 'Jitsi Web', 'Open meet.jit.si in Firefox; requires a network connection'),
      ] },
      { name: 'WRITE', tools: [
        t('documents', 'DOCUMENTS', 'Writer', 'LibreOffice letters, reports and other text'),
        t('sheets', 'SHEETS', 'Calc', 'LibreOffice tables and figures'),
        t('slides', 'SLIDES', 'Impress', 'LibreOffice presentations'),
        t('notes', 'NOTES', 'Joplin', 'Notes that link to one another'),
        t('reader', 'READER', 'Papers', 'Read and sign PDF documents'),
      ] },
      { name: 'ORGANISE', tools: [
        t('browser', 'BROWSER', 'Firefox', 'Pages on the web'),
        t('files', 'FILES', 'Nautilus', 'Folders and files on this machine and the shares'),
        t('vault', 'VAULT', 'KeePassXC', 'Passwords and keys, locked'),
      ] },
    ],
  },
  {
    id: 'system',
    name: 'SYSTEM',
    purpose: 'The workbench and the machine itself',
    sections: [
      { name: 'WORKBENCH', tools: [
        t('terminal', 'TERMINAL', 'kitty', 'A command line'),
        t('editor', 'EDITOR', 'VSCodium', 'Code and configuration'),
        t('notebooks', 'NOTEBOOKS', 'Jupyter', 'Queries and analysis kept with their results'),
        t('containers', 'CONTAINERS', 'Pods', 'Connect to a configured Podman service'),
        t('machines', 'MACHINES', 'Virt Manager', 'Manage QEMU machines on a configured libvirt connection'),
        t('source', 'SOURCE', 'gitg', 'Git repositories and their history'),
      ] },
      { name: 'MACHINE', tools: [
        t('settings', 'SETTINGS', 'nwg-look', 'Application appearance, fonts and cursors'),
        t('connections', 'CONNECTIONS', 'NetworkManager', 'Wired, wireless and private networks'),
        t('displays', 'DISPLAYS', 'wdisplays', 'Screens, their size and arrangement'),
        t('sound', 'SOUND', 'pavucontrol', 'PipeWire outputs, inputs and levels'),
        t('software', 'SOFTWARE', 'Local Apps', 'Browse applications and manage pins'),
        t('accounts', 'KEYS', 'Seahorse', 'Local keys and keyrings'),
        t('logs', 'LOGS', 'GNOME Logs', 'Browse the local journal'),
        t('monitor', 'MONITOR', 'btop', 'Processor, memory, disks and network, live'),
      ] },
    ],
  },
];

const BY_ID = {};
for (const g of GROUPS) {
  g.count = 0;
  for (const s of g.sections) {
    for (const tool of s.tools) {
      tool.group = g.id;
      tool.section = s.name;
      BY_ID[tool.id] = tool;
      g.count++;
    }
  }
}

export function byId(id) {
  return BY_ID[id] || null;
}

// Only explicit desktop IDs can cross from a group to the local registry. A
// missing application must not fall through to a same-named sample or command.
const destinations = new Map([
  ['mail', ['thunderbird']], ['calendar', ['org.gnome.Calendar']], ['messages', ['element-desktop']],
  ['meetings', ['artemis-meetings']], ['documents', ['writer', 'libreoffice-writer']],
  ['sheets', ['calc', 'libreoffice-calc']], ['slides', ['impress', 'libreoffice-impress']],
  ['notes', ['appimagekit-joplin', 'joplin-desktop']], ['reader', ['org.gnome.Papers']],
  ['browser', ['firefox']], ['files', ['org.gnome.Nautilus']], ['vault', ['org.keepassxc.KeePassXC']],
  ['terminal', ['kitty', 'foot']], ['editor', ['codium', 'org.gnome.TextEditor']],
  ['notebooks', ['jupyterlab']], ['containers', ['com.github.marhkb.Pods']],
  ['machines', ['virt-manager']], ['source', ['org.gnome.gitg']], ['settings', ['nwg-look']],
  ['connections', ['nm-connection-editor']], ['displays', ['network.cycles.wdisplays']],
  ['sound', ['org.pulseaudio.pavucontrol']], ['accounts', ['org.gnome.seahorse.Application']],
  ['logs', ['org.gnome.Logs']], ['monitor', ['btop']],
  // Defense and Offense: programs of nixos/defense.nix. What is not here has no program and says so.
  ['network', ['sniffnet']], ['packets', ['org.wireshark.Wireshark', 'wireshark']], ['report', ['writer', 'libreoffice-writer']],
].concat(['signals', 'detections', 'endpoints', 'hunt', 'disk', 'reverse', 'weaknesses', 'baselines',
  'hosts', 'names', 'webchecks', 'content', 'protocols', 'sweep', 'passwords'].map((id) => [id, ['artemis-' + id]])));

export function destination(id, apps) {
  if (id === 'software') return { kind: 'shelf' };
  if (id === 'exposure') return { kind: 'watch' };
  const choices = destinations.get(id);
  if (!choices) return { kind: 'sample' };
  const match = choices.find(key => apps.some(a => a.id === key));
  return match ? { kind: 'app', id: match } : { kind: 'missing' };
}

/** How many of a group's tools open something on this machine. */
export function ready(group, apps) {
  return group.sections.reduce((n, sec) => n + sec.tools.filter((tool) => ['app', 'shelf', 'watch'].indexOf(destination(tool.id, apps).kind) >= 0).length, 0);
}

// Recent and running marks are part of the sample watch, not usage history.
export const RECENT = ['terminal', 'cases', 'packets', 'mail'];
const RUNNING = ['terminal', 'signals', 'cases', 'mail'];

// The engagement the offense tools work within: who allowed it, on what, until when.
export const ENGAGEMENT = { id: 'ENG-0007', name: 'Internal assessment', scope: '10.20.0.0/16', until: '19 DEC' };

// A group's sections as two columns: sections whole and in order, split where the longer column
// is shortest (a heading counts as a line).
// On this machine (`here`) a tool nothing answers for is left out, and so is a heading over nothing:
// what is only planned is in the documents. A missing program stays, and says it is missing.
export function columns(groupId, here) {
  const g = GROUPS.find((x) => x.id === groupId);
  const sections = !here ? g.sections : g.sections
    .map((s) => Object.assign({}, s, { tools: s.tools.filter((tool) => destination(tool.id, []).kind !== 'sample') }))
    .filter((s) => s.tools.length > 0);
  const lines = sections.map((s) => s.tools.length + 1);
  const total = lines.reduce((a, b) => a + b, 0);
  let best = lines.length;
  let bestLong = total;
  let left = 0;
  for (let k = 1; k < lines.length; k++) {
    left += lines[k - 1];
    const long = Math.max(left, total - left);
    if (long < bestLong) {
      bestLong = long;
      best = k;
    }
  }
  return [sections.slice(0, best), sections.slice(best)];
}

function two(n) {
  return n < 10 ? '0' + n : String(n);
}

// What the panel holds at a minute: Artemis's three suggestions (what the moment needs, each with
// its reason; `asks` when it waits on the operator), the counts beside tools, what is open.
export function startAt(minute) {
  const h = headerAt(minute);
  const past = SCENARIO.events.filter((e) => e.at <= minute);
  const opened = past.filter((e) => e.kind === 'case' && e.act === 'open');
  const accepted = past.some((e) => e.kind === 'operator' && e.act === 'accept');
  const contained = past.some((e) => e.kind === 'state' && e.act === 'contained');
  const live = opened.length && !contained ? opened[opened.length - 1] : null;
  const silent = h.coverage.total - h.coverage.reporting;

  const picks = [];
  if (h.waitingOnYou > 0) {
    picks.push({ tool: 'containment', reason: h.waitingOnYou === 1 ? '1 proposal waits on you' : h.waitingOnYou + ' proposals wait on you', asks: true });
  }
  if (live && accepted) {
    picks.push({ tool: 'cases', reason: live.id + ': containment under way' });
    picks.push({ tool: 'hunt', reason: h.artemis.line });
    picks.push({ tool: 'timeline', reason: past.length + ' events since ' + two(Math.floor(past[0].at / 60)) + ':' + two(past[0].at % 60) });
  } else if (live) {
    picks.push({ tool: 'cases', reason: live.id + ' opened ' + (minute - live.at) + ' min ago' });
    picks.push({ tool: 'identities', reason: h.identitiesAtRisk + ' identities at risk' });
  } else if (h.detections1h > 0) {
    picks.push({ tool: 'detections', reason: h.detections1h + ' in the last hour' });
  }
  // A quiet estate: its posture.
  picks.push({ tool: 'exposure', reason: h.exposure + ' services face the internet' });
  picks.push({ tool: 'endpoints', reason: silent + ' sensors are silent' });
  picks.push({ tool: 'cases', reason: h.cases + ' open, ' + h.myCases + ' yours' });
  const suggestions = [];
  for (const p of picks) {
    if (suggestions.length < 3 && !suggestions.some((x) => x.tool === p.tool)) suggestions.push({ tool: p.tool, reason: p.reason, asks: !!p.asks });
  }

  const badges = {
    cases: { text: String(h.cases), asks: false },
    detections: { text: String(h.detections24h), asks: false },
    exposure: { text: String(h.exposure), asks: false },
    identities: { text: String(h.identitiesAtRisk), asks: false },
    endpoints: { text: h.coverage.reporting + '/' + h.coverage.total, asks: false },
  };
  if (h.waitingOnYou > 0) badges.containment = { text: String(h.waitingOnYou), asks: true };

  return {
    suggestions,
    badges,
    running: RUNNING,
    recent: RECENT,
    engagement: ENGAGEMENT,
    operator: { watch: h.watch.name, time: h.watch.text },
  };
}

const estate = makeEstate();

// Unlike the eight Glass shortcuts, this index must not collapse shared artwork.
// Commands never enter the view model. Resolve a current entry again at dispatch.
function available(e) {
  return e.id && e.name && !e.noDisplay && e.command && e.command[0];
}

export function entry(entries, id) {
  return entries.find(e => e.id === id && available(e));
}

export function localApps(entries) {
  const apps = new Map();
  for (const e of entries) {
    if (!available(e) || apps.has(e.id)) continue;
    apps.set(e.id, { id: e.id, name: e.name, icon: e.icon || '', terminal: !!e.runInTerminal });
  }
  return [...apps.values()].sort((a, b) => a.name.localeCompare(b.name) || a.id.localeCompare(b.id));
}

export function matches(apps, query) {
  const q = query.trim().toLowerCase();
  const words = q.split(/\s+/);
  // Qt's Array.sort can reorder equal ranks. Partition without moving ties:
  // typing and clearing a query must put the same app under the pointer.
  const prefix = [], rest = [];
  for (const a of apps) {
    const text = (a.name + ' ' + a.id).toLowerCase();
    if (!words.every(w => text.includes(w))) continue;
    (a.name.toLowerCase().startsWith(q) ? prefix : rest).push(a);
  }
  return prefix.concat(rest);
}

export const PIN_LIMIT = 4;

export function pins(saved, apps) {
  let ids;
  try { ids = JSON.parse(saved); } catch (_) { return []; }
  if (!Array.isArray(ids)) return [];
  return [...new Set(ids)].map(id => apps.find(a => a.id === id)).filter(Boolean).slice(0, PIN_LIMIT);
}

export function togglePin(saved, apps, id) {
  const ids = pins(saved, apps).map(a => a.id);
  const i = ids.indexOf(id);
  if (i >= 0) ids.splice(i, 1);
  else if (ids.length < PIN_LIMIT && apps.some(a => a.id === id)) ids.push(id);
  else return saved;
  return JSON.stringify(ids);
}

// Search as consultation: tools (every word found in the name, the engine, the line about it,
// the section or the group; a name that starts with the query first), then the estate's assets
// and the cases, what the scenario has in play first.
// Outside a rehearsal (`sample` false) there is no estate to search and no sample tool to find.
export function search(query, minute, sample = true) {
  const q = String(query || '').trim().toLowerCase();
  const out = { query: q, tools: [], assets: [], cases: [] };
  if (!q) return out;
  const words = q.split(/\s+/);
  const scored = [];
  let n = 0;
  for (const g of GROUPS) {
    for (const s of g.sections) {
      for (const tool of s.tools) {
        n++;
        if (!sample && destination(tool.id, []).kind === 'sample') continue;
        const name = tool.name.toLowerCase();
        const engine = tool.engine.toLowerCase();
        const hay = name + ' ' + engine + ' ' + tool.about.toLowerCase() + ' ' + s.name.toLowerCase() + ' ' + g.name.toLowerCase();
        if (!words.every((w) => hay.indexOf(w) >= 0)) continue;
        const rank = name.indexOf(q) === 0 ? 0 : name.indexOf(q) > 0 ? 1 : engine.indexOf(q) >= 0 ? 2 : 3;
        scored.push({ rank, n, tool });
      }
    }
  }
  scored.sort((a, b) => a.rank - b.rank || a.n - b.n);
  out.tools = scored.slice(0, 7).map((x) => x.tool);
  if (sample && q.length >= 2) {
    const past = SCENARIO.events.filter((e) => e.at <= minute);
    const inPlay = past.map((e) => e.asset).filter(Boolean);
    const hits = estate.assets.filter((a) => a.id.toLowerCase().indexOf(q) >= 0 || a.name.toLowerCase().indexOf(q) >= 0);
    hits.sort((a, b) => (inPlay.indexOf(b.id) >= 0) - (inPlay.indexOf(a.id) >= 0));
    out.assets = hits.slice(0, 3).map((a) => ({ id: a.id, kind: a.kind, name: a.name, team: a.team }));
    out.cases = past
      .filter((e) => e.kind === 'case' && (e.id.toLowerCase().indexOf(q) >= 0 || e.text.toLowerCase().indexOf(q) >= 0))
      .slice(0, 2)
      .map((e) => ({ id: e.id, text: e.text }));
  }
  return out;
}
