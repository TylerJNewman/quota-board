# Quota Board

See which AI account has room left and which limit resets next. Quota Board is a macOS companion to [CodexBar](https://github.com/steipete/CodexBar). It opens a full-screen grid, keeps each reported allowance separate, and shows a countdown beside the local reset time.

![Quota Board showing five fictional subscriptions and the next reset](docs/demo.png)

The screenshot uses demo data. Your providers and account count come from your own Mac.

## Download

Get the [macOS app](https://github.com/TylerJNewman/quota-board/releases/latest/download/QuotaBoard-macOS.zip) for Apple silicon and Intel Macs running macOS 14 or later. Unzip it and put Quota Board in Applications. Set up CodexBar for live usage. The release is ad hoc signed and has no Apple notarization. If macOS blocks the download, use the source build below.

## Try it without an account

Use a Mac with Swift 6 and the Xcode Command Line Tools. Run `xcode-select --install` first if needed.

```sh
git clone https://github.com/TylerJNewman/quota-board.git
cd quota-board
make demo
```

Press **Esc** to close the demo. The demo runs from the build folder and skips the CodexBar CLI. If you forked this repo, substitute your fork's clone URL.

## Use live data

1. Install [CodexBar](https://github.com/steipete/CodexBar/releases) and configure your providers there. The live integration was tested with version 0.86.0.
2. Run `make run` to try it from this checkout. Run `make install` to put the app in `~/Applications`.
3. Open **Quota Board** from Spotlight. For the optional global shortcut, run `make hotkey` after installation.

**Control–Option–Q** opens or hides the installed board. The shortcut installs a per-user macOS login helper. If another app owns the combination, free it before installing the helper. Run `make unhotkey` to unload and remove it.

| Key | Action |
| --- | --- |
| S | Cycle skins. Your Mac remembers the last selection. |
| 1 | Tiles, with the next used-up limit to unlock, or else the nearest reset, highlighted |
| 2 | Compare allowances by account |
| 3 | Upcoming resets in chronological order |
| Left or right arrow | Switch views |
| Command–R | Refresh |
| Escape or Command–Q | Quit the board. The optional shortcut can reopen it. |

## Skins

Click **Skin** at the bottom right or press **S** in any view. The board starts in **Modern**, with colored bars on a dark background. **Corsa** gives single-allowance tiles an analog gauge. **Rams** uses a light face with a graduated scale and orange pointer. **Rams Black** keeps the scale on a matte black face with warm white markings and orange accents. The numbers always show the percentage remaining. Press **1** to see the instruments in Tiles.

![Rams Black with fictional demo accounts](docs/rams-black.png)

## Where the numbers come from

By default, the app runs `codexbar dashboard --identity redacted --no-cost --timeout 25` when opened, on wake, and every five minutes. It looks for the Homebrew CLI or the helper bundled with CodexBar in Applications. The [dashboard v1 snapshot](https://github.com/steipete/CodexBar/blob/main/docs/dashboard-api.md) determines which providers and account rows appear. When a provider returns separate accounts, the board uses neutral numbered labels. Some providers expose only the selected account.

The bars show quota **remaining**. They cannot tell you a raw token count. A missing timestamp stays unavailable. A passed deadline shows “Awaiting update” until a new reading arrives. Provider data can be cached by CodexBar.

## Choose specific accounts

For custom names, order, or multiple saved token accounts, create `~/.config/quota-board/accounts.json` outside this checkout. This optional list **replaces automatic discovery**. Start with entries your local [CodexBar CLI](https://github.com/steipete/CodexBar/blob/main/docs/cli.md) can read.

```json
[
  {"provider": "codex", "label": "Studio"},
  {"provider": "claude", "label": "Home", "index": 1},
  {"provider": "claude", "label": "Studio", "index": 2},
  {"provider": "antigravity", "label": "Home", "index": 1},
  {"provider": "antigravity", "label": "Studio", "index": 2}
]
```

- **provider** is a single CLI provider ID. **label** is your display name. Use one to 24 entries.
- Omit **index** to use the provider's current account. Repeating an unindexed provider would read the same account twice.
- **index** is one-based and applies only to providers with token accounts saved in CodexBar. Verify access with `codexbar usage --provider claude --account-index 2 --json --no-credits`. Keep that output private. Recheck labels if you reorder accounts in CodexBar.
- CodexBar 0.86.0 does not support indexed selection for Codex. Leave its index out. An unsupported selection or missing saved account shows “Quota unavailable”. A browser login alone may not populate the CLI's token accounts.

## Privacy and development

Quota Board launches a local process and displays its result in a nonpersistent WebKit view. It does not need its own API key, proxy, web server, or cloud account. CodexBar handles provider connections and authentication. Only provider names, display labels, and usage windows go to the view. Keep account configuration, personal screenshots, and raw CLI responses out of commits.

Run `make test` from the checkout in a logged-in Mac desktop session. It compiles the app and shortcut, tests the parsers, and renders the demo in WebKit. The demo screenshots are written to `.build/demo.png` and `.build/rams-black.png`. Run `make package` to create the universal `.build/QuotaBoard-macOS.zip` using an SDK that supports both architectures.

The build is locally signed. To update, quit the app, pull your changes, and run `make install`. A prior installation with the same bundle ID is moved to `~/Applications/Quota Board.app.previous`. Move that backup before installing another update. To uninstall, run `make unhotkey` if enabled and move the app to Trash. Your CodexBar configuration is independent.

Inspired by [Evangelion UI Modern](https://www.ff.bio/ui/evangelion). Independent project, distributed under the [MIT License](LICENSE).
