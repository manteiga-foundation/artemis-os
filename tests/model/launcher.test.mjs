import { expect, test } from 'bun:test';
import * as Start from '../../shell/world/start.mjs';
import * as Windows from '../../shell/world/windows.mjs';

const editor = { id: 'org.gnome.TextEditor', name: 'Text Editor', icon: 'text', command: ['gnome-text-editor'] };
const viewer = { id: 'view', name: 'Document Viewer', icon: 'text', command: ['viewer'] };
const term = { id: 'term', name: 'Terminal', runInTerminal: true, command: ['term', 'a b'] };
const entries = [viewer, editor, term, editor, { id: 'missing', name: 'Not installed', command: [] },
  { id: 'private', name: 'Helper', command: ['helper'], noDisplay: true }];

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
