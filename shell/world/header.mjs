// What the header reads at a minute of the scenario. Pure: the same minute gives the same header.
import { hash, makeEstate } from './estate.mjs';
import { SCENARIO } from './scenario.mjs';

// The condition ladder, lowest to highest. The words shown are the shell's (candidates there).
export const LEVELS = ['calm', 'watch', 'alert', 'engaged', 'containing'];

const estate = makeEstate();
const EXPOSED = estate.assets.filter((a) => a.exposed).length;
const REPORTING = estate.assets.filter((a) => a.reporting).length;

function two(n) {
  return n < 10 ? '0' + n : String(n);
}

const MONTHS = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];

// The clock at a minute of the scenario, read in a zone `offset` minutes east of UTC: the day
// moves with it.
export function clockAt(minute, offset) {
  const d = new Date(Date.UTC(SCENARIO.date[0], SCENARIO.date[1] - 1, SCENARIO.date[2]) + (minute + offset) * 60000);
  return { day: two(d.getUTCDate()) + ' ' + MONTHS[d.getUTCMonth()], hh: two(d.getUTCHours()), mm: two(d.getUTCMinutes()) };
}

function upTo(minute, kind) {
  return SCENARIO.events.filter((e) => e.at <= minute && (!kind || e.kind === kind));
}

// Signals per minute: the day's slow rise, steady noise, and a swell around each detection.
export function signalsAt(minute) {
  const day = 900 + Math.round((260 * (720 - Math.abs(minute - 720))) / 720);
  const noise = hash(minute, 161) - 80;
  let swell = 0;
  for (const e of SCENARIO.events) {
    if (e.kind !== 'detection') continue;
    const d = minute - e.at;
    if (d >= -1 && d <= 5) swell += [120, 420, 300, 210, 140, 80, 40][d + 1] * (e.severity / 4);
  }
  return Math.round(day + noise + swell);
}

function levelAt(minute) {
  if (upTo(minute, 'state').some((e) => e.act === 'contained')) return 1;
  if (upTo(minute, 'operator').some((e) => e.act === 'accept')) return 4;
  let worst = 0;
  for (const e of upTo(minute, 'detection')) worst = Math.max(worst, e.severity);
  return worst === 0 ? 0 : worst - 1;
}

function artemisAt(minute) {
  const hers = upTo(minute, 'artemis');
  const last = hers.length ? hers[hers.length - 1] : null;
  const accepted = upTo(minute, 'operator').map((e) => e.proposal);
  const waiting = hers.filter((e) => e.act === 'propose' && accepted.indexOf(e.id) < 0);
  const contained = upTo(minute, 'state').some((e) => e.act === 'contained');
  const detections = upTo(minute, 'detection');
  const fresh = detections.filter((e) => minute - e.at <= 1);
  let state = 'watching';
  if (contained) state = 'watching';
  else if (waiting.length) state = 'waiting';
  else if (last && (last.act === 'contain' || last.act === 'sweep')) state = 'acting';
  else if (accepted.length) state = 'acting';
  else if (fresh.length) state = 'thinking';
  else if (last && last.act === 'hunt') state = 'hunting';
  let line = 'Watching the estate';
  if (state === 'waiting') line = waiting[0].text;
  else if (state === 'thinking') line = fresh[fresh.length - 1].text;
  else if (state !== 'watching') line = last.text;
  return { state, line, waiting: waiting.length };
}

export function headerAt(minute) {
  const b = SCENARIO.before;
  const detections = upTo(minute, 'detection');
  const opened = upTo(minute, 'case').filter((e) => e.act === 'open');
  const artemis = artemisAt(minute);

  const cleared = upTo(minute).filter((e) => e.clears).map((e) => e.clears);
  const risky = [];
  for (const e of detections) if (e.risks && cleared.indexOf(e.risks) < 0 && risky.indexOf(e.risks) < 0) risky.push(e.risks);

  const values = [];
  const ticks = [];
  for (let i = 0; i < 60; i++) {
    const m = minute - 59 + i;
    values.push(signalsAt(m));
    for (const e of SCENARIO.events) {
      if (e.at === m && (e.kind === 'detection' || e.kind === 'artemis' || e.kind === 'operator')) ticks.push({ i, kind: e.kind });
    }
  }

  const onWatch = minute - SCENARIO.watch.startedAt;
  const level = levelAt(minute);
  return {
    minute,
    level,
    condition: LEVELS[level],
    // The estate's readouts
    cases: b.cases + opened.length,
    detections24h: b.detections24h + detections.length,
    detections1h: detections.filter((e) => minute - e.at < 60).length,
    exposure: EXPOSED,
    coverage: { reporting: REPORTING, total: estate.assets.length },
    identitiesAtRisk: b.identitiesAtRisk + risky.length,
    timeToContainMin: b.timeToContainMin,
    // The operator's day
    waitingOnYou: artemis.waiting,
    myCases: b.myCases + opened.filter((e) => e.mine).length,
    dueToday: b.dueToday,
    newSinceWatch: detections.length + opened.length,
    pulse: { values, ticks, now: values[59] },
    artemis: { state: artemis.state, line: artemis.line },
    watch: { name: SCENARIO.watch.name, minutes: onWatch, text: two(Math.floor(onWatch / 60)) + ':' + two(onWatch % 60) },
    clock: clockAt(minute, 0),
    // The machine itself: processor and memory in percent, its link in megabits a second (what
    // comes in follows the estate's signals).
    sys: {
      cpu: 9 + hash(minute * 7, 9),
      mem: 31 + hash(minute * 13, 4),
      net: { link: 'linked', down: Math.round(values[59] / 50) + hash(minute * 5, 4), up: 2 + hash(minute * 11, 4) },
    },
  };
}
