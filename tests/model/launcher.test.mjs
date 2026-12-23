import { expect, test } from 'bun:test';
import * as Start from '../../shell/world/start.mjs';
import * as Windows from '../../shell/world/windows.mjs';

const editor = { id: 'org.gnome.TextEditor', name: 'Text Editor', icon: 'text', command: ['gnome-text-editor'] };
const viewer = { id: 'view', name: 'Document Viewer', icon: 'text', command: ['viewer'] };
const term = { id: 'term', name: 'Terminal', runInTerminal: true, command: ['term', 'a b'] };
const entries = [viewer, editor, term, editor, { id: 'missing', name: 'Not installed', command: [] },
  { id: 'private', name: 'Helper', command: ['helper'], noDisplay: true }];

test('the grouped menu resolves desktop IDs, never labels, fuzzy names or raw commands', () => {
  expect(Start.destination).toBeFunction();
  const registry = ['writer', 'calc', 'impress', 'kitty', 'org.gnome.Nautilus', 'firefox', 'codium', 'artemis-meetings'].map(id => ({ id }));
  for (const [id, desktop] of Object.entries({ documents: 'writer', sheets: 'calc', slides: 'impress',
    terminal: 'kitty', files: 'org.gnome.Nautilus', browser: 'firefox', editor: 'codium', meetings: 'artemis-meetings' })) {
    expect(Start.destination(id, registry)).toEqual({ kind: 'app', id: desktop });
    expect(Start.destination(id, [{ id: desktop + '-other', name: desktop }])).toEqual({ kind: 'missing' });
  }
  expect(Start.destination('editor', [editor])).toEqual({ kind: 'app', id: editor.id });
  expect(Start.destination('software', [])).toEqual({ kind: 'shelf' });
  for (const id of ['cases', 'containment', 'shutdown', 'toString', '__proto__', 'unknown']) {
    expect(Start.destination(id, [{ id }])).toEqual({ kind: 'sample' });
  }
  // Drawn, not built: no program answers for these, and none may be guessed for them.
  const planned = ['intel', 'timeline', 'memory', 'specimens', 'cases', 'playbooks', 'containment', 'evidence', 'identities', 'cloud',
    'console', 'paths', 'validate', 'emulate', 'wireless', 'exercise', 'findings'];
  for (const g of Start.GROUPS) {
    for (const tool of g.sections.flatMap(s => s.tools)) {
      const expected = { software: 'shelf', exposure: 'watch' }[tool.id] || (planned.includes(tool.id) ? 'sample' : 'missing');
      expect(Start.destination(tool.id, []).kind).toBe(expected);
    }
  }
});

test('local search keeps distinct desktop IDs, not hidden, commandless or demo entries', () => {
  expect(Start.localApps).toBeFunction();
  const apps = Start.localApps(entries);
  expect(apps.map(a => a.id)).toEqual(['view', 'term', editor.id]);
  expect(Start.matches(apps, ' EDITOR gnome ')).toEqual([apps[2]]);
  expect(Start.matches(apps, 'term')[0].terminal).toBe(true);
  expect(Start.matches(apps, 'VSCodium')).toEqual([]);
  expect(JSON.stringify(apps)).not.toContain('gnome-text-editor');
});

test('the current registry, not a saved command or a catalogue ID, decides what can run', () => {
  expect(Start.entry(entries, editor.id)).toBe(editor);
  for (const id of ['editor', 'private', 'missing']) expect(Start.entry(entries, id)).toBeUndefined();
  expect(Start.entry([viewer], editor.id)).toBeUndefined();
});

test('pin changes persist only desktop IDs and never resurrect a removed program as another one', () => {
  const apps = Start.localApps(entries);
  expect(Start.pins).toBeFunction();
  for (const bad of ['not JSON', '{}', '[false,42]', 'null']) expect(Start.pins(bad, apps)).toEqual([]);
  const saved = JSON.stringify(['missing', editor.id, 'view', editor.id]);
  expect(Start.pins(saved, apps).map(a => a.id)).toEqual([editor.id, 'view']);
  expect(Start.pins(saved, [apps[0]])).toEqual([apps[0]]);
  expect(Start.togglePin(saved, apps, 'view')).toEqual(JSON.stringify([editor.id]));
  expect(Start.togglePin('[]', apps, 'editor')).toBe('[]');
  const many = Array.from({ length: 5 }, (_, i) => ({ id: 'app' + i }));
  const full = JSON.stringify(many.slice(0, 4).map(a => a.id));
  expect(Start.togglePin(full, many, 'app4')).toBe(full);
});

test('rail reserves bounded launch tiles, yielding to windows under pressure', () => {
  const view = Windows.rail([], 1, '');
  const base = Windows.measure(view, 500);
  const pins = Start.localApps(entries);
  const room = base.width + 2 * Windows.TILE;
  const m = Windows.measure(view, room, pins);
  expect(m.width).toBe(room);
  expect(Windows.place(view, m).map(i => i.kind)).toEqual(['key', 'pin', 'pin', 'tab']);
  expect(Windows.place(view, m)[1].app.id).toBe('view');
  expect(Windows.measure(view, base.width, pins).width).toBe(base.width);
});

test('on this machine Start offers what can open and leaves plans to the documents', () => {
  const kinds = (columns) => columns.flat().flatMap(s => s.tools).map(tool => Start.destination(tool.id, []).kind);
  for (const g of Start.GROUPS) {
    const here = Start.columns(g.id, true);
    expect(kinds(here)).not.toContain('sample');
    expect(here.flat().every(s => s.tools.length > 0)).toBe(true); // no heading over nothing
    expect(here.length).toBe(2);
    // The rehearsal keeps the whole catalogue, and nothing real is lost from the short one.
    const all = Start.columns(g.id).flat().flatMap(s => s.tools);
    expect(all.length).toBe(g.count);
    expect(here.flat().flatMap(s => s.tools).length).toBe(all.filter(tool => Start.destination(tool.id, []).kind !== 'sample').length);
  }
  // The words of a plan lead to what this machine does have, or to nothing.
  expect(Start.search('wireless', 0, false).tools.map(x => x.id)).toEqual(['connections']);
  expect(Start.search('aircrack', 0, false).tools).toEqual([]);
  expect(Start.search('aircrack', 0, true).tools.map(x => x.id)).toEqual(['wireless']);
  expect(Start.search('nmap', 0, false).tools.map(x => x.id)).toEqual(['hosts']);
});
