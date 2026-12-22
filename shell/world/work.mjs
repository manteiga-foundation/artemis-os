// Open work, standing on the Glass: every window the operator has, in the order it was last used, on
// a ring around the core. The last one used is in front; time runs back into the glass. Pure: it is
// given `hyprctl clients` and says where each window stands, in the Glass's own units.

/** Windows drawn at once; the rest are counted. */
export const LIMIT = 7;
/** Half the room between the wings, and the size of the window in front. */
export const HALF = 330;
const WIDE = 236;
const TALL = 150;

const HELD = 'special:minimized';
const MARK = 'minimized-from-';

/** The operator's windows, the last used first. Minimised ones are work too; helpers are not. */
export function open(clients) {
  return clients
    .filter((c) => c && c.address && c.mapped !== false && c.workspace && (c.workspace.id > 0 || c.workspace.name === HELD))
    .slice()
    .sort((a, b) => a.focusHistoryID - b.focusHistoryID)
    .map((c) => {
      const held = c.workspace.name === HELD;
      const tag = (c.tags || []).map(String).find((t) => t.indexOf(MARK) === 0);
      const from = held ? (tag ? Number(tag.slice(MARK.length)) : 0) : c.workspace.id;
      const size = c.size && c.size[0] > 0 && c.size[1] > 0 ? c.size : [16, 10];
      return { address: c.address, title: c.title || c['class'] || 'Window', app: c['class'] || '', held, from, size, place: held ? (from ? `MINIMISED FROM ${from}` : 'MINIMISED') : `WORKSPACE ${from}` };
    });
}

/** The part of a crowd that is drawn: as many as fit, always with the one in front among them. */
export function shown(list, front) {
  if (list.length <= LIMIT) return list;
  const at = Math.max(0, list.findIndex((w) => w.address === front));
  const from = Math.max(0, Math.min(list.length - LIMIT, at - Math.floor(LIMIT / 2)));
  return list.slice(from, from + LIMIT);
}

/** The window `by` steps from the one in front. */
export function turn(list, front, by) {
  if (!list.length) return '';
  const at = list.findIndex((w) => w.address === front);
  if (at < 0) return list[0].address;
  return list[(at + by + list.length * 8) % list.length].address;
}

/**
 * Where each window stands when the ring has turned `front` steps (a fraction while it moves).
 * x and y are from the ring's centre; `turn` is the pane's own angle in degrees; `depth` runs from 1
 * in front to 0 at the back. `tall` stretches the ring with a taller glass.
 */
export function ring(list, front, tall) {
  const n = list.length;
  return list.map((w, i) => {
    let step = i - front;
    if (n > 1) step -= n * Math.round(step / n); // the shorter way round
    // Neighbours stand well apart even when there are few; many share the whole ring.
    const angle = step * Math.min(1.02, (2 * Math.PI) / Math.max(1, n));
    const depth = (1 + Math.cos(angle)) / 2;
    const scale = 0.4 + 0.6 * depth * depth;
    const fit = Math.min(WIDE / w.size[0], TALL / w.size[1]);
    const pw = Math.max(96, w.size[0] * fit) * scale;
    const ph = Math.max(60, w.size[1] * fit) * scale;
    const reach = HALF - pw / 2 - 6;
    return {
      address: w.address, i, front: Math.abs(step) < 0.5, depth, scale,
      w: pw, h: ph,
      x: Math.max(-reach, Math.min(reach, 268 * Math.sin(angle))),
      y: (-118 + 208 * depth) * (tall || 1),
      turn: -38 * Math.sin(angle),
      light: 0.3 + 0.7 * depth,
    };
  });
}
