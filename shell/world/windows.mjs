// The windows, for the rail. Hyprland says what windows there are (its `clients`); this file
// says what the rail draws of them (rail), how much room that takes (measure), what is shown of
// one window when it is pointed at (preview), and the orders the rail gives the compositor (lua).
// Pure: nothing is asked of the compositor here. Minimising itself lives with the compositor,
// in home/hypr/windows.lua; the two share the names below. No object spread: QML reads this file.

/** The workspace minimised windows wait on, and the tag that says which one a window left. */
export const HELD = 'special:minimized';
export const MARK = 'minimized-from-';

// The rail's own measures, in layout pixels. An item's width includes the gap after it.
export const SLATE_MAX = 188; // a window with its title
export const SLATE_MIN = 108;
export const TILE = 36; //       a window as its icon alone
export const TAB = 30; //        a workspace's number
export const KEY = 92; //        the key to the Glass
export const PAD = 12;

const idOf = (c) => (c.workspace && typeof c.workspace.id === 'number' ? c.workspace.id : null);
const isHeld = (c) => !!c.workspace && c.workspace.name === HELD;
const onScreenOrder = (a, b) => a.at[0] - b.at[0] || a.at[1] - b.at[1] || (a.address < b.address ? -1 : 1);

/** A class said plainly: its last part, in capitals. */
export function appName(cls) {
  const last = String(cls || '').split('.').pop();
  return last ? last.toUpperCase() : 'WINDOW';
}

function titleOf(c) {
  const title = String(c.title || '').trim();
  return title || c.class || 'Window';
}

/**
 * What the rail shows: a group for every workspace that holds a window and for the one in view
 * (`active`, its id), each window where it stands on screen; and the held ones apart. `focused`
 * is the address of the window in use, or ''.
 */
export function rail(clients, active, focused) {
  const shown = clients.filter((c) => c.mapped !== false && c.address);
  const groups = new Map();
  if (typeof active === 'number' && active > 0) groups.set(active, []);
  for (const c of shown) {
    const id = idOf(c);
    if (id === null || id <= 0) continue; // a special workspace: held, or a helper's own
    if (!groups.has(id)) groups.set(id, []);
    groups.get(id).push(c);
  }
  const held = shown
    .filter(isHeld)
    .sort((a, b) => b.focusHistoryID - a.focusHistoryID || (a.address < b.address ? -1 : 1)) // the last one minimised stands last
    .map((c) => {
      const tag = (c.tags || []).map(String).find((t) => t.indexOf(MARK) === 0);
      const from = tag ? Number(tag.slice(MARK.length)) : NaN;
      return { address: c.address, app: c.class || '', title: titleOf(c), from: Number.isInteger(from) ? from : null };
    });
  const out = [...groups.keys()]
    .sort((a, b) => a - b)
    .map((id) => ({
      id,
      here: id === active,
      windows: groups.get(id).sort(onScreenOrder).map((c) => ({
        address: c.address,
        app: c.class || '',
        title: titleOf(c),
        focused: id === active && c.address === focused,
        maximized: c.fullscreen === 1,
        floating: !!c.floating,
      })),
    }));
  const here = out.find((g) => g.here);
  return { groups: out, held, glass: !here || here.windows.length === 0, open: out.reduce((n, g) => n + g.windows.length, 0) };
}

/**
 * The room the rail takes within `avail` pixels. Windows of the workspace in view and held ones
 * carry their titles while there is room for it (each gives up width alike, down to SLATE_MIN);
 * windows elsewhere are tiles. Without room for titles everything is a tile.
 */
export function measure(view, avail, pinned = []) {
  const count = (here) => view.groups.filter((g) => g.here === here).reduce((n, g) => n + g.windows.length, 0);
  const titled = count(true) + view.held.length;
  const tiles = count(false);
  const base = 2 * PAD + KEY + TAB * (view.groups.length + (view.held.length ? 1 : 0)) + TILE * tiles;
  const minimum = base + titled * (base + titled * SLATE_MIN <= avail ? SLATE_MIN : TILE);
  const pins = pinned.slice(0, Math.max(0, Math.floor((avail - minimum) / TILE)));
  const fixed = base + pins.length * TILE;
  const each = titled ? Math.floor((avail - fixed) / titled) : SLATE_MAX;
  const titles = each >= SLATE_MIN;
  const slate = titles ? Math.min(SLATE_MAX, each) : TILE;
  const width = fixed + slate * titled;
  return { titles, slate, width, fits: width <= avail, pins };
}

/**
 * Where each thing stands on the rail, left to right: the key to the Glass, each workspace's
 * number with its windows after it, then the held ones behind a mark of their own. `x` and `w`
 * are along the rail; a width includes the gap after the thing.
 */
export function place(view, m) {
  const out = [];
  let x = PAD;
  const put = (item, w) => {
    out.push(Object.assign(item, { x, w }));
    x += w;
  };
  put({ kind: 'key' }, KEY);
  for (const app of m.pins) put({ kind: 'pin', app }, TILE);
  for (const g of view.groups) {
    put({ kind: 'tab', id: g.id, here: g.here }, TAB);
    const titled = g.here && m.titles;
    for (const w of g.windows) {
      put({ kind: titled ? 'slate' : 'tile', address: w.address, app: w.app, title: w.title, focused: w.focused, held: false, here: g.here, workspace: g.id }, titled ? m.slate : TILE);
    }
  }
  if (view.held.length) {
    put({ kind: 'heldtab' }, TAB);
    for (const w of view.held) {
      put({ kind: m.titles ? 'slate' : 'tile', address: w.address, app: w.app, title: w.title, focused: false, held: true, here: false, workspace: w.from }, m.titles ? m.slate : TILE);
    }
  }
  return out;
}

/**
 * The name of a window's icon: that of the installed application (a desktop entry: id, icon,
 * startupClass) whose id, window class, or the last part of whose dotted id is the window's
 * class. '' when no application answers to it.
 */
export function icon(cls, entries) {
  const want = String(cls || '').toLowerCase();
  if (!want) return '';
  const low = (s) => String(s || '').toLowerCase();
  const hit =
    entries.find((e) => low(e.id) === want) ||
    entries.find((e) => low(e.startupClass) === want) ||
    entries.find((e) => low(e.id).split('.').pop() === want);
  return hit ? hit.icon || '' : '';
}

/** What is shown of one window while the pointer rests on its place in the rail; null if it is gone. */
export function preview(view, address) {
  const hit = view.held.find((w) => w.address === address);
  if (hit) {
    const where = hit.from === null ? 'MINIMISED' : 'MINIMISED FROM WORKSPACE ' + hit.from;
    return { address, title: hit.title, line: appName(hit.app) + '  //  ' + where, held: true,
      actions: [{ id: 'restore', label: 'RESTORE' }, { id: 'maximize', label: 'MAXIMISE' }, { id: 'close', label: 'CLOSE' }] };
  }
  for (const g of view.groups) {
    const w = g.windows.find((x) => x.address === address);
    if (!w) continue;
    return { address, title: w.title, line: appName(w.app) + '  //  WORKSPACE ' + g.id, held: false,
      actions: [{ id: 'minimize', label: 'MINIMISE' }, { id: 'maximize', label: w.maximized ? 'PUT BACK' : 'MAXIMISE' }, { id: 'close', label: 'CLOSE' }] };
  }
  return null;
}

// Orders. Each is a line of Lua for `hyprctl eval`. Only a window's address or a whole number
// is ever written into one: a title is the application's to choose and must never arrive at
// the compositor as code.
function addressed(fn) {
  return (address) => {
    if (typeof address !== 'string' || !/^0x[0-9a-f]+$/.test(address)) throw new Error('not a window address');
    return 'require("windows").' + fn + '("address:' + address + '")';
  };
}
export const lua = {
  press: addressed('press'),
  enter: addressed('enter'),
  minimize: addressed('minimize'),
  restore: addressed('restore'),
  maximize: addressed('maximize'),
  close: addressed('close'),
  glass: () => 'require("windows").glass()',
  workspace: (id) => {
    if (typeof id !== 'number' || !Number.isInteger(id) || id < 1) throw new Error('not a workspace');
    return 'hl.dispatch(hl.dsp.focus({ workspace = ' + id + ' }))';
  },
};
