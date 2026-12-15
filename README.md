# BeOUT+ TV data

Public data read by the BeOUT+ TV app: background pictures, photo packs, fonts, pages, league catalogue,
games and quiz, market prices and remote flags. No code, no keys.

Each branch holds one kind of data:

| Branch | Content |
|---|---|
| `master` | `assets/` (backgrounds, fonts), `dist/` (pages), `photos/` (pictures, `packs.json`) |
| `data-catalogue` | league catalogue |
| `data-games` | games and quiz |
| `data-markets` | market prices (updated daily) |
| `urtv-data` | remote flags |

A scheduled workflow (`.github/workflows/sync.yml`, every 3 hours) copies updates from the original
open-source project, [tshi-dev/UrTV](https://github.com/tshi-dev/UrTV) (MIT), and rewrites its addresses to point here.
To stop following the original project, disable that workflow; to add your own pictures, commit them to `photos/`
(a later sync replaces files that also exist upstream, so give your files their own names).
