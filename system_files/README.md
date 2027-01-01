# system_files

Files only. Every path inside a subtree is the final path on the image root, so a
subtree can be copied onto `/` with no path translation.

| Subtree | Copied by | Rule |
|---|---|---|
| `shared/` | every image, including headless/server | Must be safe to copy whole on a machine with no desktop. Nothing here may depend on `fristad/`. |
| `fristad/` | desktop image only | Desktop shell, commands, themes, icons, skel configs. |

There is no `server/` subtree yet. Server-only defaults will get one when a server
image needs them; until then `shared/` is the server surface.

Rules for both subtrees:

- Only these top-level dirs are allowed: `etc/`, `usr/`.
- `etc/skel/` is the only place user defaults live. Nothing user-scoped goes elsewhere.
- Symlinks stay symlinks. Files under `usr/bin/` and versioned hooks keep mode `100755` in git.
- No secrets, no personal data, no mutable user state.
- No package installation: anything that needs pacman belongs in the image factory.

`scripts/validate-tree.sh` enforces the placement rules.

`README.md` and `.gitkeep` files are repo documentation only. The layer build drops them.
