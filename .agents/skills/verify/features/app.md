# Herdr desktop app

Use the app side of the box. Installation and shortcuts are described in
[RECIPE.md](../../../../herdr-app/RECIPE.md).

- Open and close with `cmd-e`. Check that no Files panel opens and the user's
  explorer mappings stay intact. Switch between two shells, one in a nested
  repository folder. Reopening follows the exact shell directory, even after
  a manual `:cd`, and retains buffers. See `files-open-where-you-are.sh`.
- Zoom a shell over nvim. One press reveals and focuses the existing pane.
  Zoom nvim itself and press again to close it. See `nvim-behind-zoom.sh`.
- From a chat, `cmd-e` and `cmd-o` use its backing agent. Check
  `files-open-from-chat.sh` and [picker](picker.md). The picker is a separate
  overlay (`mod.open:herdr-nvim-picker`).
- Run `:HerdrPreview` on a saved Markdown buffer. Check the terminal font size,
  updates on save and Source returning to the original buffer and directory.
  An unsaved file should produce a warning. See `preview-font-size.sh`.
- With Snacks enabled, check that an inline Mermaid diagram appears without
  scrolling on first attach and after reopening the pane.
- Send comments through hc from both the sidebar and another terminal nvim.
  See [annotations](annotations.md).
- Check other mods can still open a path with
  `<appHome>/mods/herdr-nvim/bin/herdr-nvim open --tab <tab> <file>:<line>`.
- Install twice, then uninstall. Preserve unrelated layouts and key bindings,
  remove legacy upstream edits and keep unsaved work. Check the offline
  installer separately with `bash herdr-app/e2e/mirror-install.sh` after
  `cargo build --bins --example herdr_app_stub`.
