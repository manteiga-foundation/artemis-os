// This machine on watch: what the header, the panel under its condition and Start say when nothing is
// rehearsed. It turns the readings of machine.mjs into a condition with its reasons. A reason names
// what was seen, which source said so, when, and one next step.
//
// The ladder is the estate's (header.mjs LEVELS), but a machine by itself never climbs past ALERT:
// ENGAGED, CONTAINING and the hostile red belong to an incident a person has confirmed.
// Pure, and read by QML: Object.assign instead of object spread.

const LADDER = ['calm', 'watch', 'alert'];
const MONTHS = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
/** Refused sign-ins within this many seconds of one another are one attempt told by several programs. */
const SAME_ATTEMPT = 4;
const BURST = { count: 5, within: 600 };
const DAY = 86400;

const two = (n) => (n < 10 ? '0' + n : String(n));
const utc = (seconds) => new Date(seconds * 1000).toISOString().slice(11, 19) + ' UTC';
const plural = (n, one, many) => `${n} ${n === 1 ? one : many}`;

export function clockAt(seconds, offset) {
  const d = new Date((seconds + offset * 60) * 1000);
  return { day: two(d.getUTCDate()) + ' ' + MONTHS[d.getUTCMonth()], hh: two(d.getUTCHours()), mm: two(d.getUTCMinutes()) };
}

function onWatch(seconds) {
  const m = Math.max(0, Math.floor(seconds / 60));
  if (m >= 6000) return `${Math.floor(m / 1440)}D ${two(Math.floor(m / 60) % 24)}H`;
  return two(Math.floor(m / 60)) + ':' + two(m % 60);
}

function attempts(times) {
  const out = [];
  for (const t of times.slice().sort((a, b) => a - b)) if (!out.length || t - out[out.length - 1] > SAME_ATTEMPT) out.push(t);
  return out;
}

/**
 * The machine as a watch. `expected` holds the doors ("tcp/22") the operator has said belong here:
 * they stay in the figures and stop raising the condition.
 */
export function watchAt(state, view, reading, expected, now) {
  const fresh = reading.status === 'LOCAL';
  const at = state.last ? utc(state.last.time) : '';
  const journal = state.journal;
  const heard = !!(journal && journal.readable);
  const id = view.identity;

  const sources = [
    { id: 'processor', name: 'PROCESSOR', ok: fresh && !!reading.valid.processor },
    { id: 'memory', name: 'MEMORY', ok: fresh && !!reading.valid.memory },
    { id: 'network', name: 'NETWORK', ok: fresh && !!reading.valid.network },
    { id: 'doors', name: 'DOORS', ok: fresh && state.listen.length > 0 },
    { id: 'sessions', name: 'SESSIONS', ok: fresh && state.sessions.length > 0 },
    { id: 'services', name: 'SERVICES', ok: fresh && !!state.identity },
    { id: 'storage', name: 'STORAGE', ok: fresh && view.storage.length > 0 },
    { id: 'journal', name: 'JOURNAL', ok: fresh && heard },
  ];
  const ok = (key) => sources.find((s) => s.id === key).ok;

  const reasons = [];
  const add = (level, key, text, source, step, more) => reasons.push(Object.assign({ id: key, level, text, source, step, utc: at }, more || {}));

  const open = view.doors.filter((d) => d.scope === 'all' || d.scope === 'address');
  const refused = heard ? attempts(journal.refused.filter((t) => now - t < DAY)) : [];
  if (fresh) {
    for (const unit of state.failed) add(2, `failed:${unit}`, `${unit} failed`, 'Service manager', 'journal');
    if (id.firewallLabel === 'OFF') add(2, 'firewall', 'The firewall is off', 'Service manager', 'sockets');
    for (const a of view.attention) if (a.id.indexOf('full:') === 0 || a.id === 'memory') add(2, a.id, a.text, a.id === 'memory' ? 'Kernel memory counters' : 'Mounted volumes', 'monitor');
    const burst = refused.filter((t) => now - t < BURST.within).length;
    if (burst >= BURST.count) add(2, 'refused', `${burst} refused sign-ins in ten minutes`, 'Journal, authentication', 'journal');
    else if (refused.length) add(1, 'refused', `${plural(refused.length, 'refused sign-in', 'refused sign-ins')} in the last day`, 'Journal, authentication', 'journal', { utc: utc(refused[refused.length - 1]) });
    for (const d of open) {
      if (expected.indexOf(d.key) >= 0) continue;
      add(1, `door:${d.key}`, `${d.port}/${d.proto}${d.name ? ' ' + d.name : ''} answers ${d.scope === 'all' ? 'on every interface' : 'on a network address'}`, 'Listening sockets', 'sockets', { expect: d.key });
    }
    for (const s of view.sessions) if (s.remote) { add(1, 'remote', 'Someone is signed in from elsewhere', 'Session manager', 'sockets'); break; }
    for (const s of sources) if (!s.ok && (s.id === 'journal' || s.id === 'doors' || s.id === 'services')) add(1, `gap:${s.id}`, `${s.name[0]}${s.name.slice(1).toLowerCase()} did not answer`, 'Collector', '');
  }
  reasons.sort((a, b) => b.level - a.level);

  const level = fresh ? reasons.reduce((v, r) => Math.max(v, r.level), 0) : -1;
  const asks = reasons.filter((r) => r.level === 2).length;
  const line = !fresh ? 'No current reading of this machine.'
    : asks ? `${plural(asks, 'thing needs', 'things need')} you.`
      : reasons.length ? `${plural(reasons.length, 'thing', 'things')} to know. Nothing needs you now.`
        : 'Nothing reported needs you.';

  // The last hour of the journal, a minute at a time.
  const minute = Math.floor(now / 60);
  const values = [];
  const ticks = [];
  for (let i = 0; i < 60; i++) {
    const m = minute - 59 + i;
    values.push(heard ? journal.minutes[m] || 0 : 0);
    if (heard && journal.errors[m]) ticks.push({ i, kind: 'operator' });
  }
  for (const t of refused) {
    const i = Math.floor(t / 60) - (minute - 59);
    if (i >= 0 && i < 60) ticks.push({ i, kind: 'detection' });
  }
  // The minute under way is still being written: say the last whole one while it is empty.
  const latest = heard ? journal.minutes[minute] || journal.minutes[minute - 1] || 0 : null;

  return {
    kind: 'local',
    level,
    condition: fresh ? LADDER[level] : 'unknown',
    line,
    reasons,
    sources,
    waitingOnYou: asks,
    doors: fresh && ok('doors') ? open.length : null,
    peers: fresh ? view.peers.length : null,
    refused: fresh && heard ? refused.length : null,
    pulse: { values, ticks, now: latest },
    artemis: { state: 'standby', line: 'No assistant is connected' },
    watch: { name: 'ON WATCH', text: journal && journal.since > 0 ? onWatch(now - journal.since) : '—' },
    clock: clockAt(now, 0),
    machine: { host: id.host, os: id.os, kernel: id.kernel, generation: id.generation },
    at,
    now,
  };
}

/** What the next person needs, as plain text: seen, by what, when; and what was not observed. */
export function handover(w) {
  const d = new Date(w.now * 1000);
  const missing = w.sources.filter((s) => !s.ok).map((s) => s.name[0] + s.name.slice(1).toLowerCase());
  const pad = (label) => (label + '             ').slice(0, 13);
  const steps = { sockets: 'review Connections', journal: 'read the Journal', monitor: 'look at Processes' };
  const out = [
    `ARTEMIS OS HANDOVER  ${two(d.getUTCDate())} ${MONTHS[d.getUTCMonth()]} ${d.getUTCFullYear()}  ${two(d.getUTCHours())}:${two(d.getUTCMinutes())} UTC`,
    '',
    pad('Machine') + [w.machine.host, w.machine.os, w.machine.kernel ? 'kernel ' + w.machine.kernel : '', w.machine.generation].filter(Boolean).join(', '),
    pad('Condition') + w.condition.toUpperCase() + '. ' + w.line,
    pad('On watch') + w.watch.text,
    pad('Reading') + (w.at || 'none') + `, ${w.sources.length - missing.length} of ${w.sources.length} sources`,
    pad('Not observed') + (missing.length ? missing.join(', ') : 'nothing missing'),
    '',
    w.reasons.length ? 'Open points' : 'Open points  none',
  ];
  w.reasons.forEach((r, i) => {
    out.push(`  ${i + 1}. ${r.text}. ${r.source}, ${r.utc}.${steps[r.step] ? ` Next: ${steps[r.step]}.` : ''}`);
  });
  out.push('', 'These sources report what they can see. This is not proof that nothing happened.', '');
  return out.join('\n');
}

// ---------------------------------------------------------------- Start, from the same reading

const OPENS = { door: 'exposure', refused: 'signals', failed: 'logs', full: 'files', memory: 'monitor', firewall: 'connections', remote: 'connections', gap: 'signals' };
const CLASSES = { kitty: 'terminal', foot: 'terminal', firefox: 'browser', thunderbird: 'mail', codium: 'editor', 'org.gnome.TextEditor': 'editor', 'org.gnome.Nautilus': 'files', 'org.wireshark.Wireshark': 'packets', 'org.keepassxc.KeePassXC': 'vault', 'org.gnome.Papers': 'reader', 'org.gnome.Calendar': 'calendar', Element: 'messages', 'org.pulseaudio.pavucontrol': 'sound', 'nwg-look': 'settings', 'org.gnome.Logs': 'logs' };

/** Suggestions, open marks and the footer's words for Start (start.mjs `startAt` holds the sample's). */
export function startFrom(w, classes) {
  const suggestions = [];
  const say = (tool, reason, asks) => {
    if (suggestions.length < 3 && !suggestions.some((s) => s.tool === tool)) suggestions.push({ tool, reason, asks: !!asks });
  };
  for (const r of w.reasons) say(OPENS[r.id.split(':')[0]] || 'signals', r.text, r.level === 2);
  say('baselines', 'Review how this machine is set up');
  say('weaknesses', 'Compare packages with known weaknesses');
  say('endpoints', 'Ask this machine a question');
  const running = [];
  for (const c of classes) if (CLASSES[c] && running.indexOf(CLASSES[c]) < 0) running.push(CLASSES[c]);
  const badges = {};
  if (w.doors !== null) badges.exposure = { text: String(w.doors), asks: false };
  return {
    kind: 'local', suggestions, badges, running,
    recent: ['terminal', 'packets', 'baselines', 'mail'],
    engagement: null,
    operator: { watch: w.watch.name, time: w.watch.text },
  };
}
