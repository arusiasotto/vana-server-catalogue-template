# Catalogue lists

Players configure the vana-client with your **GitHub repository root** (for example `https://github.com/my-org/my-server-mods`). The client fetches:

| File | Client UI |
|------|-----------|
| `catalogue/mods.json` | **Mods → Get mods → Server** (Lua mods and optional pack entries) |
| `catalogue/dats.json` | **Mods → DATs → Server** (DAT packs and material packs) |

Both lists use **format 1**: a top-level `"format": 1` and a `"mods"` array. Schema matches [lenonk/vana-client `catalogue/README.md`](https://github.com/lenonk/vana-client/blob/master/catalogue/README.md).

## Ids that already exist on stock

The client merges **Standard** (lenonk) with **Server** (your repo). Entries whose **`id` is already on the standard list are not shown on the Server tab** — stock is canonical. To ship a variant of a stock mod, use a **new id** (fork and rename) or land changes **upstream** in lenonk’s catalogue. Listing the same `id` here with a different `version` does not override stock.

## `mods.json` fields (summary)

| Field | Meaning |
|-------|---------|
| `id` | Install folder name: letters, digits, `_`, `-`. For Lua mods, match the folder under `assets/mods/` (or your tree) and `mod.toml` if it declares an id. |
| `name` | Shown in the client. |
| `kind` | `lua` (default), `pack` (DAT layout), or `materials` (material maps pack). |
| `version` | Semver string. **Bump** when any listed file changes so installed copies get **Update**. For Lua mods, keep in sync with `mod.toml`. |
| `authors`, `description` | Shown in help text. |
| `homepage` | Optional; not shown in-client (for humans reading the JSON). |
| `files` | **Lua mods:** each mod file with `path`, `url` (GitHub raw on `github.com`), `sha256` (64 hex), `size` (bytes). **Packs:** release archives with `url`, `sha256`, `size` (no `path`). |

The client rejects downloads whose SHA-256 does not match the catalogue entry.

## Publishing Lua mods from this repo

1. Add or edit files under `crates/vana-client/assets/mods/<id>/` (or another layout—then point each `files[].url` at the raw file).
2. Set `version` in `mod.toml` and in the catalogue entry.
3. Recompute SHA-256: `sha256sum <file>` (Linux) or `shasum -a 256 <file>` (macOS).
4. Set each file’s `url` to  
   `https://raw.githubusercontent.com/<owner>/<repo>/master/<path/to/file>`  
   (branch **`master`** unless you change client expectations).

After you rename the repository from the template default, search-and-replace `owner/repo` in every `url` in `mods.json`.

## `dats.json`

Optional. Leave `"mods": []` if you only ship Lua mods. Pack entries use `kind` `pack` or `materials` and list release archives in `files` (see upstream README).

## Manual check

```bash
python3 -m json.tool catalogue/mods.json >/dev/null
python3 -m json.tool catalogue/dats.json >/dev/null
```

CI in `.github/workflows/validate-catalogue.yml` runs the same JSON checks on push.