<h1 align="center">tmux-music-revamped</h1>

<div align="center">

<strong>Now playing in your tmux status bar, without ever blocking the status render.</strong>

English &nbsp;|&nbsp; [日本語](README.ja.md) &nbsp;|&nbsp; [简体中文](README.zh-Hans.md) &nbsp;|&nbsp; [繁體中文（香港）](README.zh-HK.md)

[![ci](https://img.shields.io/github/actions/workflow/status/tmux-revamped/tmux-music-revamped/ci.yml?branch=main&style=flat-square&label=ci)](https://github.com/tmux-revamped/tmux-music-revamped/actions/workflows/ci.yml)
[![release](https://img.shields.io/github/v/release/tmux-revamped/tmux-music-revamped?style=flat-square&label=release)](https://github.com/tmux-revamped/tmux-music-revamped/releases/latest)
[![openssf scorecard](https://img.shields.io/ossf-scorecard/github.com/tmux-revamped/tmux-music-revamped?style=flat-square&label=openssf%20scorecard)](https://scorecard.dev/viewer/?uri=github.com/tmux-revamped/tmux-music-revamped)
[![license](https://img.shields.io/github/license/tmux-revamped/tmux-music-revamped?style=flat-square&label=license)](LICENSE)

<p align="center">
  <a href="#quick-start"><strong>Quick start</strong></a> &nbsp;|&nbsp;
  <a href="#usage">Usage</a> &nbsp;|&nbsp;
  <a href="#how-it-works">How it works</a> &nbsp;|&nbsp;
  <a href="#screens">Screens</a>
</p>

</div>

<p align="center">
  <img src="screens/hero.gif" alt="music-revamped showing the track in the status line, skipping and pausing from its menu and keys, cutting long names and switching to the options render mode" width="800">
</p>

```console
$ music-revamped refresh
Refreshed. So What is playing.
$ music-revamped status now
So What - Miles Davis
```

**7** placeholders, **4** player backends, **1** key bound by default, tmux **3.2** or later.

---

## Quick start

### Prerequisites

| Tool | Version | Used for |
| :----- | :-------- | :--------- |
| tmux | 3.2 or later | the family floor |
| a player | one of four | `nowplaying-cli` on macOS, `playerctl`, `cmus-remote`, or Spotify through `osascript` on macOS |
| gum | optional | the menu, tables and colours of `music-revamped`; without it every command prints plain text |

### Install

With [TPM](https://github.com/tmux-plugins/tpm), add the plugin to `~/.tmux.conf` and press `prefix + I`:

```tmux
set -g @plugin 'tmux-revamped/tmux-music-revamped'
```

To install by hand, clone the repository and run the entrypoint from `~/.tmux.conf`:

```bash
git clone https://github.com/tmux-revamped/tmux-music-revamped ~/.tmux/plugins/tmux-music-revamped
```

```tmux
run-shell ~/.tmux/plugins/tmux-music-revamped/music-revamped.tmux
```

`make install` in the clone also puts `music-revamped` in `~/.local/bin`, with its man page and completions under `~/.local/share`.

### Verify

```bash
~/.tmux/plugins/tmux-music-revamped/bin/music-revamped doctor
```

## Usage

The plugin shows the current track, its play state, a progress bar and the elapsed and total time in the status line. A player is queried in the background, so the status line reads a cached value and never waits on the player. Cached values live in tmux options, and no temp file is written.

A menu on `prefix + M-m` plays, pauses and skips tracks.

| Backend | Platform | Reads | Controls |
| :-------- | :--------- | :-----: | :--------: |
| `nowplaying-cli` | macOS | Yes | No |
| `playerctl` | Linux | Yes | Yes |
| `cmus-remote` | Linux and macOS | Yes | Yes |
| Spotify through `osascript` | macOS | Yes | Yes |

Put placeholders in `status-left` or `status-right` before the plugin loads:

```tmux
set -g @music_revamped_max_len '25'
set -g status-left '#{music_icon} #{music} '
```

| Placeholder | Output |
| :------------ | :------- |
| `#{music}` | Title and artist, such as `Song - Band` |
| `#{music_icon}` | An icon for playing, paused or stopped |
| `#{music_status}` | `playing`, `paused`, `stopped` or `unknown` |
| `#{music_title}` | Track title |
| `#{music_artist}` | Track artist |
| `#{music_progress}` | A bar of elapsed time against track length |
| `#{music_time}` | Elapsed and total time, such as `0:30/3:20` |

When no player is found, every placeholder renders empty. [`examples/status-left.tmux.conf`](examples/status-left.tmux.conf) holds a complete example.

| Command | What it does |
| :-------- | :------------- |
| `music-revamped apply` | Binds the keys and fills the placeholders now; the entry point runs it when tmux loads the plugin |
| `music-revamped list` | Prints every command `apply` would send and changes nothing; `--json` prints one object |
| `music-revamped status NAME [FORM]` | Prints one placeholder, `now`, `icon`, `status`, `title`, `artist`, `progress` or `time`, in its `medium` or `compact` form when one is given; the status line runs it |
| `music-revamped refresh` | Reads the player now and says what is playing |
| `music-revamped play-pause` | Plays or pauses |
| `music-revamped next` | Skips to the next track |
| `music-revamped prev` | Goes back to the previous track |
| `music-revamped daemon` | Publishes the placeholders on every tick, for the `options` render mode; `apply` starts it |
| `music-revamped doctor` | One row per dependency: the player it reads, the player it controls and any key left alone |
| `music-revamped version` | The version, then the tmux version |
| `music-revamped help` | The help page; `man music-revamped` documents the same commands and settings |
| `music-revamped` | On a terminal, a menu |

## Configuration

Every option is also a command option with dashes, such as `--max-len 25`, and an environment variable, such as `MUSIC_REVAMPED_MAX_LEN`; the command line wins over the environment, and the environment over the tmux option. An empty tmux option means its default. `doctor` names any setting that holds a value the plugin does not know. One given to `apply` rides on every binding, every menu item and every status call.

### Display options

| Option | Default | Meaning |
| :------- | :-------- | :-------- |
| `@music_revamped_interval` | `5` | Seconds a reading stays fresh before the player is queried again |
| `@music_revamped_format` | `%s - %s` | `printf` format for title and artist in `#{music}` |
| `@music_revamped_max_len` | `0` | Cut title and artist in `#{music}` to this many characters and add `...`; `0` keeps them whole |
| `@music_revamped_before` | empty | Text placed before `#{music}` when there is a track to show |
| `@music_revamped_after` | empty | Text placed after `#{music}` when there is a track to show |
| `@music_revamped_auto_hide` | `1` | `1` hides the icon unless a track is playing or paused; `0` always shows it |
| `@music_revamped_playing_icon` | `>` | Icon while playing |
| `@music_revamped_paused_icon` | `\|\|` | Icon while paused |
| `@music_revamped_stopped_icon` | `[]` | Icon while stopped |
| `@music_revamped_unknown_icon` | empty | Icon when the state is unknown |
| `@music_revamped_progress_width` | `10` | Cells in the progress bar |
| `@music_revamped_progress_full` | U+2588, full block | Filled progress cell |
| `@music_revamped_progress_empty` | U+2591, light shade | Empty progress cell |
| `@music_revamped_time_format` | `%s/%s` | `printf` format for elapsed and total time |

### Key options

| Option | Default | Meaning |
| :------- | :-------- | :-------- |
| `@music_revamped_menu_key` | `M-m` | Prefix key that opens the playback menu; `off` unbinds it |
| `@music_revamped_playpause_key` | empty | Prefix key that toggles play and pause |
| `@music_revamped_next_key` | empty | Prefix key that skips to the next track |
| `@music_revamped_prev_key` | empty | Prefix key that goes back to the previous track |

### Render mode

| Option | Default | Meaning |
| :------- | :-------- | :-------- |
| `@music_revamped_render` | `jobs` | `jobs` turns each placeholder into a `#()` call; `options` turns it into a read of a tmux option |
| `@music_revamped_medium` | `now icon status title artist time` | Placeholders a client between the two breakpoints shows, `all` or `off` |
| `@music_revamped_compact` | `now icon status` | Placeholders a client below the lower breakpoint shows, `all` or `off` |
| `@revamped_breakpoints` | `120 200` | The two widths in columns, shared by the family, that pick the full, medium and compact forms; `off` keeps the full form |

In `jobs` mode, tmux runs the script on every status redraw. In `options` mode, each placeholder becomes a read such as `#{E:@music_revamped_out_title}`, and one background process per server writes every value the status line uses in a single tmux call. A control key publishes the new state at once.

```tmux
set -g @music_revamped_render 'options'
```

### Status width

A narrower client first draws shorter forms and then hides placeholders, so a crowded status line still fits, as a web page adapts to a phone, a tablet and a desktop. In the medium form `now` drops the artist, the title and the artist are cut to half of `max_len`, the progress bar to half its width and the time to the elapsed part; in the compact form `now`, the title and the artist are cut to 12 characters and end in `...`, the progress bar to 5 cells and the time to the elapsed minutes and seconds. The icon and the status draw the same at every width. tmux picks the form per client while it draws, so no process runs. Below the higher of the two widths in the shared `@revamped_breakpoints`, `120 200` by default, a client shows only the placeholders `@music_revamped_medium` names; below the lower one, only those `@music_revamped_compact` names. `all` keeps every placeholder, `off` none, and `@revamped_breakpoints` set to `off` shows every placeholder at any width. The names are the ones `status` takes, such as `now` for `#{music}`.

```tmux
set -g @revamped_breakpoints '100 180'
set -g @music_revamped_compact 'now'
```

### Internal state

The plugin writes these options itself. Do not set them.

| Option | Holds |
| :------- | :------ |
| `@music_revamped_published` | Space-separated metrics the status line uses, written at load so `options` mode publishes only those |
| `@music_revamped_out_<metric>` | The rendered value of each published metric in `options` mode |
| `@music_revamped_ticker_pid` | The process id of the background process that owns publishing |

## Key bindings

| Key | Action | Default |
| :---- | :------- | :-------- |
| `prefix + M-m` | Playback menu: `p` play or pause, `n` next, `b` previous | Bound |
| `@music_revamped_playpause_key` | Play or pause | Unbound |
| `@music_revamped_next_key` | Next track | Unbound |
| `@music_revamped_prev_key` | Previous track | Unbound |

To give each control its own key:

```tmux
set -g @music_revamped_playpause_key 'M-p'
set -g @music_revamped_next_key 'M-n'
set -g @music_revamped_prev_key 'M-b'
```

<a id="how-it-works"></a>

## How it works

[`music-revamped.tmux`](music-revamped.tmux) replaces each placeholder in `status-left` and `status-right` with a call to [`bin/music-revamped`](bin/music-revamped), or with an option read in `options` mode. It then binds the keys.

The script reads from the first backend present: `nowplaying-cli` on macOS, then `playerctl` when it reports a player, then `cmus-remote`, then Spotify through `osascript` on macOS. With `playerctl`, the player that is playing wins over the others, and the controls act on that same player. Controls go through `playerctl`, then `cmus-remote`, then Spotify, because `nowplaying-cli` only reads.

Readings are stored as tmux options and reused for `@music_revamped_interval` seconds. A stale reading starts one detached refresh and the current call returns the cached value. In `options` mode the background process sleeps for the same interval between readings and exits when the tmux server stops or a newer process takes over.

Titles and artists have every `#` doubled before they reach the status line, so a track name cannot inject a tmux format.

<a id="screens"></a>

## Screens

<details>
<summary>Every screen, recorded inside a real tmux with <code>make screens</code>, with each key on the status line</summary>
<br>

<table>
<tr>
<td width="50%" valign="top"><img src="screens/playing.png" alt="music-revamped: The track, its progress and its times in the status line"><br><sub>The track, its progress and its times in the status line, from <code>hero.tape</code></sub></td>
<td width="50%" valign="top"><img src="screens/menu.png" alt="music-revamped: prefix M-m opens the playback menu"><br><sub><code>prefix M-m</code> opens the playback menu, from <code>hero.tape</code></sub></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="screens/next.png" alt="music-revamped: n, in the menu, skips to the next track"><br><sub><code>n</code>, in the menu, skips to the next track, from <code>hero.tape</code></sub></td>
<td width="50%" valign="top"><img src="screens/paused.png" alt="music-revamped: prefix M-p, the play or pause key, pauses"><br><sub><code>prefix M-p</code>, the play or pause key, pauses, from <code>hero.tape</code></sub></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="screens/previous.png" alt="music-revamped: prefix M-b, the previous key, goes back a track"><br><sub><code>prefix M-b</code>, the previous key, goes back a track, from <code>hero.tape</code></sub></td>
<td width="50%" valign="top"><img src="screens/cut.png" alt="music-revamped: @music_revamped_max_len cuts the title and the artist"><br><sub><code>@music_revamped_max_len</code> cuts the title and the artist, from <code>hero.tape</code></sub></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="screens/options.png" alt="music-revamped: In the options render mode each placeholder reads a tmux option"><br><sub>In the <code>options</code> render mode each placeholder reads a tmux option, from <code>hero.tape</code></sub></td>
<td width="50%" valign="top"><img src="screens/options-next.png" alt="music-revamped: prefix M-n, the next key, shows its effect at once in that mode"><br><sub><code>prefix M-n</code>, the next key, shows its effect at once in that mode, from <code>hero.tape</code></sub></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="screens/list.png" alt="music-revamped: list prints every binding"><br><sub><code>list</code> prints every binding, from <code>stills.tape</code></sub></td>
<td width="50%" valign="top"><img src="screens/status.png" alt="music-revamped: status now prints the track"><br><sub><code>status now</code> prints the track, from <code>stills.tape</code></sub></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="screens/doctor.png" alt="music-revamped: doctor"><br><sub><code>doctor</code>, from <code>stills.tape</code></sub></td>
<td width="50%" valign="top"><img src="screens/plain-menu.png" alt="music-revamped: The menu without gum"><br><sub>The menu without gum, from <code>stills.tape</code></sub></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="screens/plain-doctor.png" alt="music-revamped: doctor from the menu"><br><sub><code>doctor</code> from the menu, from <code>stills.tape</code></sub></td>
<td width="50%" valign="top"><img src="screens/version.png" alt="music-revamped: The version"><br><sub>The version, from <code>stills.tape</code></sub></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="screens/error.png" alt="music-revamped: An unknown command"><br><sub>An unknown command, from <code>stills.tape</code></sub></td>
<td width="50%" valign="top"><img src="screens/accent.png" alt="music-revamped: An accent from MUSIC_REVAMPED_ACCENT"><br><sub>An accent from <code>MUSIC_REVAMPED_ACCENT</code>, from <code>stills.tape</code></sub></td>
</tr>
<tr>
<td width="50%" valign="top"><img src="screens/themes.png" alt="music-revamped: The header in six themes"><br><sub>The header in six themes, from <code>themes.tape</code></sub></td>
<td width="50%" valign="top"><img src="screens/help.png" alt="music-revamped: The help page"><br><sub>The help page, from <code>help.tape</code></sub></td>
</tr>
</table>

The recordings run the real plugin and tmux. A small script stands in for the player, and the keys really drive it.

</details>

## Portability

The plugin is POSIX `sh`. CI runs every suite on each row below.

| Shell | Status |
| :------ | :------- |
| `dash`, `/bin/sh` on macOS | Supported |
| `bash` 3.2 and 5.x, the system's `zsh` and Homebrew's | Supported |

| System | Status |
| :------- | :------- |
| macOS | Tahoe on Apple Silicon, with the tools it ships, Homebrew's GNU tools and Homebrew's uutils |
| Linux | Ubuntu 26.04 on x86_64 and arm64, with GNU coreutils, uutils and BusyBox |

## Development

| Command | What it runs |
| :-------- | :------------- |
| `make fmt` | shfmt `-i 2` on every script |
| `make lint` | shfmt, ShellCheck, mandoc, yamllint and actionlint, at zero findings |
| `make test` | The bats suites under the system `sh` |
| `make test-all` | The suites under every installed shell, both builds of bash and zsh on macOS |
| `make test-linux` | The suites in an Ubuntu container |
| `make coverage` | bashcov on this Mac and in the Ubuntu container, merged and gated at 100 percent |
| `make screens` | The screens above, recorded from the real plugin inside tmux with VHS, on macOS |
| `make install` | The command, its man page and completions under `PREFIX` |

On macOS, `brew bundle` installs every tool these targets call, from the [`Brewfile`](Brewfile).

Commits follow the conventional commit format and go straight to `main`. After a green `ci` run on `main`, `release.yml` runs semantic-release: every `feat` or `fix` since the last tag publishes a release, stamps the version constant and adds the notes to [`CHANGELOG.md`](CHANGELOG.md).

## License

[MIT](LICENSE), copyright Gustavo Franco.

<!-- family:begin -->

## The tmux-revamped family

This plugin is one member of the tmux-revamped family. Every member carries the same contract in [`FAMILY.md`](FAMILY.md) and the same shared library, and they are built to be installed together: no member claims a key or a tmux option that another member claims.

A defect found in one member is hunted across all of them before the fix is called done.

| Member | What it does |
| --- | --- |
| [`tmux-autoreload-revamped`](https://github.com/tmux-revamped/tmux-autoreload-revamped) | Edit your tmux config, save, and watch it reload itself, no key, no command |
| [`tmux-battery-revamped`](https://github.com/tmux-revamped/tmux-battery-revamped) | Battery status for your tmux status bar, without ever blocking the status render |
| [`tmux-bluetooth-revamped`](https://github.com/tmux-revamped/tmux-bluetooth-revamped) | Every connected Bluetooth device and its battery in your tmux status bar, without blocking the render |
| [`tmux-cpu-revamped`](https://github.com/tmux-revamped/tmux-cpu-revamped) | CPU load, temperature, and frequency in your tmux status bar, without ever blocking the render |
| [`tmux-disk-revamped`](https://github.com/tmux-revamped/tmux-disk-revamped) | Disk usage for your tmux status bar, without ever blocking the status render |
| [`tmux-extract-revamped`](https://github.com/tmux-revamped/tmux-extract-revamped) | Pick a URL, path, hash or any other token off the screen with fzf and type it at the cursor, in pure shell |
| [`tmux-fzf-revamped`](https://github.com/tmux-revamped/tmux-fzf-revamped) | Switch to, kill, rename or create tmux sessions, windows and panes from fzf pickers in a popup |
| [`tmux-git-revamped`](https://github.com/tmux-revamped/tmux-git-revamped) | Show the active pane's git branch, changes and provider counts in the tmux status bar without blocking it |
| [`tmux-gpu-revamped`](https://github.com/tmux-revamped/tmux-gpu-revamped) | GPU load, temperature, clock, power and memory in the tmux status bar, from NVIDIA, AMD, Intel and Apple GPUs |
| [`tmux-kube-revamped`](https://github.com/tmux-revamped/tmux-kube-revamped) | Current Kubernetes context and namespace in the tmux status bar, parsed from kubeconfig without kubectl |
| [`tmux-launcher-revamped`](https://github.com/tmux-revamped/tmux-launcher-revamped) | Open any terminal app in a tmux popup, window or split from one menu, starting at the project root |
| [`tmux-logging-revamped`](https://github.com/tmux-revamped/tmux-logging-revamped) | Capture any pane to a file: live logging, full scrollback, or a one-shot screenshot |
| [`tmux-music-revamped`](https://github.com/tmux-revamped/tmux-music-revamped) | **this plugin**, Now playing in your tmux status bar, without ever blocking the status render |
| [`tmux-network-revamped`](https://github.com/tmux-revamped/tmux-network-revamped) | Network throughput in your tmux status bar, without ever blocking the render |
| [`tmux-pain-control-revamped`](https://github.com/tmux-revamped/tmux-pain-control-revamped) | Pane and window management bindings for tmux, version aware, vim friendly, every prefix key can be disabled |
| [`tmux-persist-revamped`](https://github.com/tmux-revamped/tmux-persist-revamped) | Save every tmux session, window and pane, auto-save on a timer, and restore it all after a reboot |
| [`tmux-plugin-template`](https://github.com/tmux-revamped/tmux-plugin-template) | The starting point for a tmux-revamped plugin: shared library, bats harness and CI |
| [`tmux-pomodoro-revamped`](https://github.com/tmux-revamped/tmux-pomodoro-revamped) | A Pomodoro timer in the tmux status bar that keeps all of its state in tmux options, with no temp files |
| [`tmux-ram-revamped`](https://github.com/tmux-revamped/tmux-ram-revamped) | RAM, swap and memory pressure in the tmux status bar, sampled in the background so the render never waits |
| [`tmux-reorder-revamped`](https://github.com/tmux-revamped/tmux-reorder-revamped) | Drag a window tab along the tmux status bar with the mouse to move that window |
| [`tmux-scroll-revamped`](https://github.com/tmux-revamped/tmux-scroll-revamped) | Send the mouse wheel to apps that scroll themselves and into tmux copy-mode everywhere else |
| [`tmux-sensible-revamped`](https://github.com/tmux-revamped/tmux-sensible-revamped) | Sensible tmux defaults, gated by tmux version and terminal, that leave the options you set alone |
| [`tmux-tiling-revamped`](https://github.com/tmux-revamped/tmux-tiling-revamped) | Tiling window management for tmux: eight layouts including BSP dwindle and spiral, with layout undo |
| [`tmux-time-revamped`](https://github.com/tmux-revamped/tmux-time-revamped) | Local and world clocks for the tmux status bar, colored by time of day, with countdowns and a DST warning |
| [`tmux-weather-revamped`](https://github.com/tmux-revamped/tmux-weather-revamped) | Weather for the tmux status bar from wttr.in, fetched in the background so the status line never waits |

<!-- family:end -->
