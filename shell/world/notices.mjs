// What applications announce (org.freedesktop.Notifications): a short stack under the header and a
// list on request. Quiet by rule: a notice leaves by itself, only one its sender calls critical
// stays, and gold is for that one. Kept in memory for this session; nothing is written down.
// Pure: every function takes a box and returns the next one.

export const STACK = 3;          // shown at once
export const KEEP = 40;          // held in the list
export const SHORTEST = 4000;    // a sender's own time is respected within these limits, in ms
export const LONGEST_STAY = 15000;
const STAY = 7000;
export const LONGEST = 280;      // letters of a body

/** A sender's words as plain text: no markup, no control or direction-changing characters. */
export function plain(text) {
  return String(text === undefined || text === null ? '' : text)
    .replace(/<br\s*\/?>/gi, ' ')
    .replace(/<[^>]*>/g, '')
    .replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'").replace(/&amp;/g, '&')
    .replace(/[\u0000-\u0008\u000b-\u001f\u007f-\u009f\u200b-\u200f\u202a-\u202e\u2066-\u2069]/g, '')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, LONGEST);
}

export function empty() {
  return { kept: [], unread: 0, quiet: false };
}

/** One more notice; a sender that uses the same id again replaces its own. */
export function add(box, n, now) {
  const asked = Number(n.timeout);
  const stays = n.urgency === 'critical' || asked === 0;
  const stay = asked > 0 ? Math.max(SHORTEST, Math.min(LONGEST_STAY, asked)) : STAY;
  const item = {
    id: n.id, app: plain(n.app) || 'Application', title: plain(n.title) || plain(n.app) || 'Notice', body: plain(n.body),
    icon: n.icon || '', critical: n.urgency === 'critical', at: now, until: stays ? 0 : now + stay,
    actions: (n.actions || []).slice(0, 3).map((a) => ({ id: a.id, text: plain(a.text).slice(0, 24) })).filter((a) => a.text),
  };
  const kept = [item].concat(box.kept.filter((x) => x.id !== n.id));
  // Room is made by what can be missed; what still needs the operator goes last.
  while (kept.length > KEEP) {
    const missable = kept.findLastIndex((x) => !x.critical || x.away);
    kept.splice(missable > 0 ? missable : kept.length - 1, 1);
  }
  return Object.assign({}, box, { kept, unread: Math.min(kept.length, box.unread + 1) });
}

const stands = (box, n, now) => !n.away && (n.until === 0 || now < n.until) && (!box.quiet || n.critical);

/** The notices on screen now, what needs the operator first, then the newest. */
export function standing(box, now) {
  const all = box.kept.filter((n) => stands(box, n, now));
  return all.filter((n) => n.critical).concat(all.filter((n) => !n.critical)).slice(0, STACK);
}

/** How many more are waiting for room in the stack. */
export function waiting(box, now) {
  return Math.max(0, box.kept.filter((n) => stands(box, n, now)).length - STACK);
}

/** Taken off the screen; it stays in the list. */
export function dismiss(box, id) {
  return Object.assign({}, box, { kept: box.kept.map((n) => (n.id === id ? Object.assign({}, n, { away: true }) : n)) });
}

export function remove(box, id) {
  return Object.assign({}, box, { kept: box.kept.filter((n) => n.id !== id) });
}

export function read(box) {
  return Object.assign({}, box, { unread: 0 });
}

export function clear(box) {
  return Object.assign({}, box, { kept: [], unread: 0 });
}

export function quiet(box, on) {
  return Object.assign({}, box, { quiet: !!on });
}

/** The hour a notice came, in UTC as every hour on this desktop. */
export function hour(ms) {
  return new Date(ms).toISOString().slice(11, 16);
}
