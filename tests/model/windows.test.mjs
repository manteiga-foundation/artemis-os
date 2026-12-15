// The windows' world: what Hyprland says of its windows (hyprctl clients -j) read into what the
// rail draws, and the orders the rail gives. The fixture is the development VM's own answer with
// five windows open on four workspaces (the user's name changed); other states are made from it.
import { test, expect, describe } from 'bun:test';
import { readFileSync } from 'node:fs';
import { HELD, MARK, rail, measure, preview, place, lua, appName, icon, SLATE_MAX, SLATE_MIN, TILE, TAB, KEY, PAD } from '../../shell/world/windows.mjs';

const CLIENTS = JSON.parse(readFileSync(new URL('./fixtures/clients.json', import.meta.url), 'utf8'));
const by = (title, ws) => CLIENTS.find((c) => c.title === title && c.workspace.id === ws);
const HTOP = by('Htop', 7).address;
const FOOT = by('operator@nixos: ~', 2).address;
/** The fixture with some windows changed: { address: { field: value } }. */
const withChanges = (changes) => CLIENTS.map((c) => (changes[c.address] ? { ...c, ...changes[c.address] } : c));
const held = (from) => ({ workspace: { address: HELD, type: 'special', name: HELD }, tags: [MARK + from] });

describe('the rail: every window, by the workspace it is on', () => {
  const v = rail(CLIENTS, 4, '');
  test('a group for each workspace that holds a window, and for the one in view, in order', () => {
    expect(v.groups.map((g) => g.id)).toEqual([1, 2, 3, 4, 7]);
    expect(v.groups.map((g) => g.here)).toEqual([false, false, false, true, false]);
    expect(v.groups.map((g) => g.windows.length)).toEqual([1, 1, 1, 0, 1]);
    expect(v.open).toBe(4);
  });
  test('a window is named by its title and its application', () => {
    expect(v.groups[4].windows[0]).toEqual({ address: HTOP, app: 'kitty', title: 'Htop', focused: false, maximized: false, floating: false });
    expect(v.groups[1].windows[0]).toMatchObject({ address: FOOT, app: 'foot', title: 'operator@nixos: ~' });
  });
  test("what is not the operator's is left out: a helper on a workspace of its own, a window not yet shown", () => {
    const all = v.groups.flatMap((g) => g.windows).map((w) => w.title);
    expect(all).not.toContain('Parallels Shared Clipboard');
    const unmapped = rail(withChanges({ [HTOP]: { mapped: false } }), 4, '');
    expect(unmapped.groups.map((g) => g.id)).toEqual([1, 2, 3, 4]);
  });
  test('nothing on the workspace in view: the Glass is seen', () => {
    expect(v.glass).toBe(true);
    expect(rail(CLIENTS, 7, HTOP).glass).toBe(false);
  });
  test('the window in use is marked, and only while its workspace is in view', () => {
    const on = rail(CLIENTS, 7, HTOP);
    expect(on.groups.find((g) => g.id === 7).windows[0].focused).toBe(true);
    expect(on.groups.flatMap((g) => g.windows).filter((w) => w.focused).length).toBe(1);
    expect(rail(CLIENTS, 4, HTOP).groups.flatMap((g) => g.windows).some((w) => w.focused)).toBe(false);
  });
  test('windows of a workspace stand as they do on screen, left to right, then top to bottom', () => {
    const three = withChanges({
      [by('operator@nixos: ~', 1).address]: { workspace: by('Htop', 7).workspace, at: [984, 700], title: 'lower right' },
      [by('operator@nixos: ~', 3).address]: { workspace: by('Htop', 7).workspace, at: [984, 64], title: 'upper right' },
    });
    expect(rail(three, 7, '').groups.find((g) => g.id === 7).windows.map((w) => w.title)).toEqual(['Htop', 'upper right', 'lower right']);
  });
  test('maximised and floating are said', () => {
    const w = rail(withChanges({ [HTOP]: { fullscreen: 1, floating: true } }), 7, HTOP).groups.find((g) => g.id === 7).windows[0];
    expect(w).toMatchObject({ maximized: true, floating: true });
  });
  test('a window without a title is called by its application; without either, a window', () => {
    const w = rail(withChanges({ [HTOP]: { title: '' } }), 7, '').groups.find((g) => g.id === 7).windows[0];
    expect(w.title).toBe('kitty');
    expect(rail(withChanges({ [HTOP]: { title: ' ', class: '' } }), 7, '').groups.find((g) => g.id === 7).windows[0].title).toBe('Window');
  });
});

describe('minimised windows are held apart', () => {
  const clients = withChanges({ [HTOP]: held(7), [FOOT]: { ...held(2), focusHistoryID: 9 } });
  const v = rail(clients, 4, '');
  test('they leave their workspace and are listed as held, with where they came from', () => {
    expect(v.groups.map((g) => g.id)).toEqual([1, 3, 4]);
    expect(v.held).toEqual([
      { address: FOOT, app: 'foot', title: 'operator@nixos: ~', from: 2 },
      { address: HTOP, app: 'kitty', title: 'Htop', from: 7 },
    ]); // the last one minimised stands last
    expect(v.open).toBe(2);
  });
  test('a held window whose origin is not known still comes back: to the workspace in view', () => {
    const lost = rail(withChanges({ [HTOP]: { ...held(7), tags: [] } }), 4, '');
    expect(lost.held[0].from).toBeNull();
  });
  test('held windows do not make the workspace in view look occupied', () => {
    expect(rail(withChanges({ [HTOP]: held(7) }), 7, '').glass).toBe(true);
  });
});

describe('how much room the rail takes', () => {
  const v = rail(CLIENTS, 7, HTOP); // one window in view, three elsewhere
  test('windows of the workspace in view and held ones carry their titles; the others are tiles', () => {
    const m = measure(v, 1340);
    expect(m.titles).toBe(true);
    expect(m.slate).toBe(SLATE_MAX);
    expect(m.width).toBeLessThanOrEqual(1340);
    expect(m.fits).toBe(true);
  });
  test('with many titled windows each gives up width alike, down to a least width', () => {
    const many = { ...v, groups: v.groups.map((g) => (g.here ? { ...g, windows: Array.from({ length: 9 }, (_, i) => ({ ...g.windows[0], address: '0x' + i })) } : g)) };
    const m = measure(many, 1340);
    expect(m.titles).toBe(true);
    expect(m.slate).toBeLessThan(SLATE_MAX);
    expect(m.slate).toBeGreaterThanOrEqual(SLATE_MIN);
    expect(m.width).toBeLessThanOrEqual(1340);
  });
  test('without room for titles every window is a tile, and it says whether even that fits', () => {
    const many = { ...v, groups: v.groups.map((g) => (g.here ? { ...g, windows: Array.from({ length: 6 }, (_, i) => ({ ...g.windows[0], address: '0x' + i })) } : g)) };
    const m = measure(many, 660); // a 1280 screen
    expect(m.titles).toBe(false);
    expect(m.slate).toBe(TILE);
    expect(m.fits).toBe(true);
    const crowd = { ...v, groups: v.groups.map((g) => (g.here ? { ...g, windows: Array.from({ length: 40 }, (_, i) => ({ ...g.windows[0], address: '0x' + i })) } : g)) };
    expect(measure(crowd, 660).fits).toBe(false);
  });
  test('an empty desktop still shows where the operator is', () => {
    const none = rail([], 1, '');
    expect(none.groups).toEqual([{ id: 1, here: true, windows: [] }]);
    expect(measure(none, 660).width).toBeGreaterThan(100);
  });
});

describe('where each thing stands on the rail', () => {
  const v = rail(withChanges({ [FOOT]: held(2) }), 7, HTOP); // 1 and 3 elsewhere, 7 in view, one held
  const m = measure(v, 1340);
  const p = place(v, m);
  test('the key to the Glass, then each workspace with its windows, then what is held', () => {
    expect(p.map((i) => i.kind)).toEqual(['key', 'tab', 'tile', 'tab', 'tile', 'tab', 'slate', 'heldtab', 'slate']);
    expect(p.filter((i) => i.kind === 'tab').map((i) => i.id)).toEqual([1, 3, 7]);
    expect(p[6]).toMatchObject({ kind: 'slate', address: HTOP, held: false, here: true, workspace: 7 });
    expect(p[8]).toMatchObject({ kind: 'slate', address: FOOT, held: true });
  });
  test('side by side with nothing over anything, filling the measured width', () => {
    expect(p[0].x).toBe(PAD);
    for (let i = 1; i < p.length; i++) expect(p[i].x).toBe(p[i - 1].x + p[i - 1].w);
    const last = p[p.length - 1];
    expect(last.x + last.w + PAD).toBe(m.width);
    expect(p[0].w).toBe(KEY);
    expect(p[1].w).toBe(TAB);
    expect(p[2].w).toBe(TILE);
    expect(p[6].w).toBe(m.slate);
  });
  test('without room for titles the windows in view are tiles too', () => {
    const tight = measure(v, 300);
    expect(place(v, tight).filter((i) => i.address).every((i) => i.kind === 'tile' && i.w === TILE)).toBe(true);
  });
});

describe("a window's icon", () => {
  const entries = [
    { id: 'kitty', icon: 'kitty', startupClass: 'kitty' },
    { id: 'org.gnome.TextEditor', icon: 'org.gnome.TextEditor', startupClass: '' },
    { id: 'firefox', icon: 'firefox', startupClass: 'firefox' },
    { id: 'code-url-handler', icon: 'vscode', startupClass: 'Code' },
  ];
  test("is that of the application whose id or window class is the window's class", () => {
    expect(icon('kitty', entries)).toBe('kitty');
    expect(icon('org.gnome.TextEditor', entries)).toBe('org.gnome.TextEditor');
    expect(icon('Firefox', entries)).toBe('firefox');
    expect(icon('code', entries)).toBe('vscode');
    expect(icon('texteditor', entries)).toBe('org.gnome.TextEditor'); // the last part of a dotted id
  });
  test('a class no application answers to has none', () => {
    expect(icon('artemis-test-window', entries)).toBe('');
    expect(icon('', entries)).toBe('');
    expect(icon('kitty', [])).toBe('');
  });
});

describe('a window seen from the rail', () => {
  test('one in use: its application and workspace; minimise, maximise, close', () => {
    expect(preview(rail(CLIENTS, 7, HTOP), HTOP)).toEqual({
      address: HTOP, title: 'Htop', line: 'KITTY  //  WORKSPACE 7', held: false,
      actions: [{ id: 'minimize', label: 'MINIMISE' }, { id: 'maximize', label: 'MAXIMISE' }, { id: 'close', label: 'CLOSE' }],
    });
  });
  test('a maximised one is put back; a held one is restored', () => {
    const max = preview(rail(withChanges({ [HTOP]: { fullscreen: 1 } }), 7, HTOP), HTOP);
    expect(max.actions[1]).toEqual({ id: 'maximize', label: 'PUT BACK' });
    const h = preview(rail(withChanges({ [HTOP]: held(7) }), 4, ''), HTOP);
    expect(h).toMatchObject({ held: true, line: 'KITTY  //  MINIMISED FROM WORKSPACE 7' });
    expect(h.actions[0]).toEqual({ id: 'restore', label: 'RESTORE' });
  });
  test('a window that is gone has nothing to show', () => {
    expect(preview(rail(CLIENTS, 4, ''), '0xdead')).toBeNull();
  });
  test("an application's name is its class, said plainly", () => {
    expect(appName('kitty')).toBe('KITTY');
    expect(appName('org.gnome.TextEditor')).toBe('TEXTEDITOR');
    expect(appName('')).toBe('WINDOW');
  });
});

describe('orders to the compositor', () => {
  test('each names the window by its address and calls home/hypr/windows.lua', () => {
    expect(lua.press(HTOP)).toBe(`require("windows").press("address:${HTOP}")`);
    expect(lua.minimize(HTOP)).toBe(`require("windows").minimize("address:${HTOP}")`);
    expect(lua.restore(HTOP)).toBe(`require("windows").restore("address:${HTOP}")`);
    expect(lua.maximize(HTOP)).toBe(`require("windows").maximize("address:${HTOP}")`);
    expect(lua.close(HTOP)).toBe(`require("windows").close("address:${HTOP}")`);
    expect(lua.glass()).toBe('require("windows").glass()');
    expect(lua.workspace(3)).toBe('hl.dispatch(hl.dsp.focus({ workspace = 3 }))');
  });
  test('nothing but an address or a whole number is ever written into an order', () => {
    // A title is the application's to choose: it must never reach the compositor as code.
    for (const bad of ['', 'Htop', '0x12"); os.execute("id', '0xZZ', '12', null, undefined, 7]) expect(() => lua.press(bad)).toThrow();
    for (const bad of ['3', 3.5, -1, NaN, '3 })) os.execute("id")', null]) expect(() => lua.workspace(bad)).toThrow();
  });
  test('the names the shell and the compositor share', () => {
    const windowsLua = readFileSync(new URL('../../home/hypr/windows.lua', import.meta.url), 'utf8');
    expect(windowsLua).toContain(`M.held = "${HELD}"`);
    expect(windowsLua).toContain(`M.mark = "${MARK}"`);
    for (const fn of ['press', 'minimize', 'restore', 'maximize', 'close', 'glass']) expect(windowsLua).toContain(`function M.${fn}(`);
  });
});
