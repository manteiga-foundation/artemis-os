// The emulated scenario: one morning on the estate, on a clock of minutes since midnight (UTC).
// A reported message leads to an account used from outside and a move between machines; Artemis
// follows it, proposes containment, the operator accepts, the estate is contained.
// Beyond what happened and when, an event may say what the Glass draws of it: `path` (the way
// taken, asset to asset, 'OUTSIDE' for beyond the estate), `acts` (what a proposal would do to
// each asset), `isolates` / `clears` / `blocks` (the asset an act contains, `done` its word).

function t(h, m) {
  return h * 60 + m;
}

export const SCENARIO = {
  date: [2026, 12, 13], // the day the minutes count from, UTC
  day: '13 DEC',
  start: t(9, 0),
  end: t(11, 40),
  watch: { name: 'DAY WATCH', startedAt: t(7, 40) },
  // What the day already held when the scenario starts.
  before: { cases: 2, myCases: 1, detections24h: 14, identitiesAtRisk: 1, dueToday: 3, timeToContainMin: 38 },
  events: [
    { at: t(9, 47), kind: 'signal', text: 'Message reported as suspicious by its recipient', asset: 'ID-0031' },
    { at: t(9, 58), kind: 'detection', severity: 2, text: 'Password entered on a look-alike sign-in page', asset: 'ID-0031', risks: 'ID-0031' },
    { at: t(9, 59), kind: 'artemis', act: 'hunt', text: 'Following the message to its other recipients' },
    { at: t(10, 6), kind: 'detection', severity: 3, text: 'Sign-in from an unfamiliar network', asset: 'ID-0031', path: ['OUTSIDE', 'ID-0031'] },
    { at: t(10, 9), kind: 'case', act: 'open', id: 'CASE-0419', text: 'Account m.okafor used from outside', mine: true },
    { at: t(10, 14), kind: 'detection', severity: 4, text: 'Remote session from WS-0143 to SRV-0012', asset: 'WS-0143', path: ['ID-0031', 'WS-0143', 'SRV-0012'] },
    { at: t(10, 17), kind: 'detection', severity: 4, text: 'Unusual directory query from SRV-0012', asset: 'SRV-0012', path: ['SRV-0012', 'SVC-0005'] },
    { at: t(10, 19), kind: 'artemis', act: 'propose', id: 'P-1', text: 'Isolate WS-0143 and sign m.okafor out everywhere', acts: { 'WS-0143': 'ISOLATE', 'ID-0031': 'SIGN OUT EVERYWHERE' } },
    { at: t(10, 24), kind: 'operator', act: 'accept', proposal: 'P-1', text: 'Containment accepted' },
    { at: t(10, 25), kind: 'artemis', act: 'contain', text: 'Isolating WS-0143', isolates: 'WS-0143', done: 'ISOLATED' },
    { at: t(10, 27), kind: 'artemis', act: 'contain', text: 'Signing m.okafor out of 6 sessions', clears: 'ID-0031', done: 'SIGNED OUT' },
    { at: t(10, 31), kind: 'detection', severity: 2, text: 'Blocked connection from SRV-0012', asset: 'SRV-0012', blocks: 'SRV-0012', done: 'CONNECTION BLOCKED' },
    { at: t(10, 44), kind: 'artemis', act: 'sweep', text: 'Checking 37 machines the account touched', machines: 37 },
    { at: t(11, 20), kind: 'state', act: 'contained', text: 'Contained: nothing new for 45 minutes' },
  ],
};

// The three moments every surface is drawn and judged at.
export const MOMENTS = {
  calm: t(9, 12),
  developing: t(10, 21),
  containing: t(10, 58),
};
