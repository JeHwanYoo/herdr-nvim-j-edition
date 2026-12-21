// Run with Node 22.15+ to exercise both overlay entry points without a live app.
import assert from "node:assert/strict";
import { registerHooks } from "node:module";

const stub = `
  export class View {}
  export const div = null, TextView = null, h_flex = null, v_flex = null, image = null,
    settings = null, setShared = null, shared = null, theme = null, watchFolder = null,
    readTextFile = null, notify = null, hc = null, openOverlay = null;
  export const appHome = () => "/app", props = () => ({ overlay: "popup" });
  export const focused = () => ({ space: "s", tab: "t", pane: "chat", cwd: "/stale" });
  export const panes = () => globalThis.shown;
  export const terminals = () => [{ state: "live", labels: { "herdr-nvim.sidebar": "t" }, address: "n" }];
  export const run = (...args) => globalThis.calls.push(args);
  export const closeOverlay = id => run("close", id);
  export const exec = async (_, args) => {
    run(args[0], JSON.parse(args.at(-1)));
    return { code: 0, stdout: args[0] === "toggle" ? "{}" : "null" };
  };
`;
registerHooks({
  resolve(spec, ctx, next) {
    return ["herdr", "gpui-kit", "gpui-base"].includes(spec)
      ? { url: "data:text/javascript," + encodeURIComponent(stub), shortCircuit: true }
      : next(spec, ctx);
  },
});
const { default: Toggle } = await import("../mods/herdr-nvim/main.js");
const { default: Picker } = await import("../mods/herdr-nvim-picker/main.js");
const ctx = { space: "s", tab: "t", pane: "chat", terminal: null };
async function press(Mod, shown) {
  globalThis.shown = shown;
  globalThis.calls = [];
  let work;
  new Mod().init({}, { spawn: fn => { work = fn(); } });
  await work;
  return globalThis.calls;
}
const close = ["close", "popup"];
const zoom = { tab: "t", pane: "shell", zoomed: true };
const editor = { tab: "t", pane: "editor", terminal: "n" };
assert.deepEqual(await press(Toggle, []), [["toggle", ctx], close]);
assert.deepEqual(await press(Picker, []), [["pick-file", ctx], close]);
assert.deepEqual(await press(Toggle, [{ ...editor, zoomed: true }]), [["toggle", ctx], close]);
assert.deepEqual(await press(Toggle, [zoom, { ...editor, tab: "other" }]), [["toggle", ctx], close]);
for (const target of [editor, { tab: "t", pane: "editor", mod: "herdr-nvim" }]) {
  assert.deepEqual(await press(Toggle, [zoom, target]), [
    ["pane.zoom", { pane: "shell" }], ["pane.focus", { pane: "editor" }], close,
  ]);
}
const { splitMermaid } = await import("../mods/herdr-nvim/mermaid.js");
assert.deepEqual(splitMermaid("# T\n\n```mermaid\ngraph TD\n  A-->B\n```\nafter"),
  [{ md: "# T\n" }, { mermaid: "graph TD\n  A-->B" }, { md: "after" }]);
assert.deepEqual(splitMermaid("~~~ Mermaid\nx\n~~~"), [{ mermaid: "x" }]);
assert.deepEqual(splitMermaid("````md\n```mermaid\nx\n```\n````"), [{ md: "````md\n```mermaid\nx\n```\n````" }]);
assert.deepEqual(splitMermaid("a\n```mermaid\nx"), [{ md: "a\n```mermaid\nx" }]);
assert.deepEqual(splitMermaid("```js\nx\n```\n[a]: http://a"), [{ md: "```js\nx\n```\n[a]: http://a" }]);
assert.deepEqual(splitMermaid("See [a][] and [b].[^n]\n```mermaid\nx\n```\n[b] again.\n\n```txt\n[c]: not one\n```\n[a]: http://a\n[b]: http://b \"B\"\n[^n]: note"),
  [{ md: "See [a][] and [b].[^n]\n\n[a]: http://a\n[b]: http://b \"B\"" }, { mermaid: "x" },
   { md: "[b] again.\n\n```txt\n[c]: not one\n```\n[a]: http://a\n[b]: http://b \"B\"\n[^n]: note\n\n[a]: http://a\n[b]: http://b \"B\"" }]);
assert.deepEqual(splitMermaid("[a]: http://a\n```mermaid\nx\n```\n```js\nunclosed"),
  [{ md: "[a]: http://a\n\n[a]: http://a" }, { mermaid: "x" }, { md: "```js\nunclosed" }]);
assert.deepEqual(splitMermaid("```` ```mermaid ```` blocks are drawn.\n\n```mermaid\nx\n```"),
  [{ md: "```` ```mermaid ```` blocks are drawn.\n" }, { mermaid: "x" }]);
assert.deepEqual(splitMermaid("```mermaid title=\"Plan\"\nx\n```"), [{ mermaid: "x" }]);
