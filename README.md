# vana-server-catalogue-template

GitHub **template repository** for a private FFXI server’s **vana-client mod/DAT catalogue**. Players paste your repo into the client; it loads `catalogue/mods.json` and `catalogue/dats.json` from the **`master`** branch via `raw.githubusercontent.com`.

Upstream reference: [lenonk/vana-client `catalogue/`](https://github.com/lenonk/vana-client/tree/master/catalogue).

## Use this template

1. On GitHub: **Use this template → Create a new repository** (public or private).
2. Clone your new repo and edit the catalogue (see [After you fork](#after-you-fork)).
3. Push to **`master`** (or keep `master` as the branch the client reads).
4. Tell players to set the **catalogue repository** to  
   `https://github.com/<you>/<your-repo>`  
   (the client also accepts `you/your-repo`).

Where they set it (stock client with per-server catalogues):

- Login lobby → **Catalogue…**
- **Mods → Get mods** or **DATs** → **Catalogue URL…**
- CLI: `vana-client catalogue set <host:port> https://github.com/<you>/<your-repo>`

## Repository layout

```text
catalogue/
  mods.json          # Server mod list (required)
  dats.json          # DAT/material packs (optional; may be empty)
  README.md          # Schema cheat sheet
crates/vana-client/assets/mods/
  <mod-id>/
    mod.toml
    init.lua
    …                # Other mod files; each must appear in mods.json with sha256
```

The template includes **`example-stub`** as a working demo. Remove it before going live.

## After you fork

| Step | Action |
|------|--------|
| 1 | Delete `crates/vana-client/assets/mods/example-stub/` and remove its entry from `catalogue/mods.json` (or replace with your mods). |
| 2 | Replace **`arusiasotto/vana-server-catalogue-template`** in every `files[].url` with **your** `owner/repo`. |
| 3 | For each mod file you list, run `sha256sum` / `shasum -a 256` and set `sha256` and `size` in JSON. |
| 4 | Keep **`version`** in `mod.toml` and `mods.json` in sync; **bump version** whenever file content changes (same rule as lenonk’s catalogue). |
| 5 | Commit and push to **`master`** so raw URLs work immediately. |

## Stock mods — do not reuse their ids

The client also loads lenonk’s **Standard** catalogue (stock mods and DAT packs). Your **Server** list is **additive**:

| Situation | What the client does |
|-----------|----------------------|
| Your `mods.json` entry uses an `id` **already on stock** | That row is **hidden** on **Get mods → Server**. Stock wins for install/update; your duplicate is ignored in the UI. |
| Your `id` is **not** on stock | Shown on the Server tab; installs from your repo; **Update** when you bump `version`. |

You **cannot** override a stock mod by listing the same `id` with different files or a higher version in this repo.

**To change stock behaviour:**

- **Fork and rename** — copy the mod to a **new** `id` (folder, `mod.toml`, and catalogue entry), customize, and list only the new id here, or  
- **Upstream** — contribute the change to [lenonk/vana-client `catalogue/`](https://github.com/lenonk/vana-client/tree/master/catalogue).

Version mismatches between your repo and stock for the **same id** do not create a second offer; players use **Standard** for that id or install your renamed fork under Server.

## Semver and updates

- Installed mods are compared by **semver** on the catalogue `version` field.
- If you change a file but **do not** bump `version`, clients that already installed that version will **not** be offered an update (by design, matching upstream behaviour).
- If you bump `version`, players see **Update** on the Server tab.

## GitHub raw URLs

Derived list URLs (what the client requests):

```text
https://raw.githubusercontent.com/<owner>/<repo>/master/catalogue/mods.json
https://raw.githubusercontent.com/<owner>/<repo>/master/catalogue/dats.json
```

Per-mod Lua files use the same host, branch, and path as in each `files[].url` entry—for example:

```text
https://raw.githubusercontent.com/<owner>/<repo>/master/crates/vana-client/assets/mods/my-mod/init.lua
```

Requirements from the client:

- `url` values should be on **`github.com`** (raw or release download URLs).
- Listed **`sha256`** must match the bytes at `url` or install fails.

You can host archives on **GitHub Releases** instead of raw paths; list each asset with `url`, `sha256`, and `size` (no `path`), as in upstream `dats.json`.

## Publishing workflow

1. Develop mod under `crates/vana-client/assets/mods/<id>/`.
2. Update `catalogue/mods.json` (new entry or version bump + refreshed hashes).
3. Push to `master`.
4. Ask players to open **Mods → Get mods → Server** and refresh (or reconnect).

No client rebuild is required for players—they only need your GitHub catalogue.

## Validation

- **CI** (if enabled): `.github/workflows/validate-catalogue.yml` parses both JSON files on every push.
- **Local:** see `catalogue/README.md`.

lenonk’s repo regenerates the official list with  
`VANA_WRITE_CATALOGUE=1 cargo test standard_mods_listed`.  
That test is specific to **lenonk/vana-client**; server operators maintain `mods.json` by hand or their own script.

## Enable “Template repository” (maintainers)

If you maintain this template on GitHub:

**Settings → General → Template repository** → check **Template repository**.

Then others see **Use this template** on the repo home page.

## License

Template text is CC0-friendly documentation; your mods and catalogue content use whatever license you choose.