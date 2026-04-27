# Codex Notify Hooks for `ntfy`

Turn Codex into a background assistant that pings you when work is done or when it needs your approval.

This setup sends push notifications for:

- completed Codex runs
- permission requests

That means less terminal watching, easier context switching, and a much smoother multi-tasking workflow.

## What It Uses

- Codex lifecycle hooks
- [`ntfy`](https://ntfy.sh) for push notifications
- `bash` and `curl`

No extra dependencies are required. If you install `jq`, permission request messages become easier to read.

## Supported Events

### `Stop`

Triggered when Codex finishes a task or turn.

Example notification title:

```text
Codex finished
```

### `PermissionRequest`

Triggered when Codex needs approval before continuing.

Example notification title:

```text
Codex needs permission
```

When `jq` is available, the notification also includes parsed request details such as the tool and command.

## Installation

### One-line install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/pascal-gujer/codex-notify-hooks/main/hooks-installer.sh)
```

### Clone and run locally

```bash
git clone https://github.com/pascal-gujer/codex-notify-hooks.git
cd codex-notify-hooks
chmod +x hooks-installer.sh
./hooks-installer.sh
```

The installer will prompt you for your `ntfy` topic and then:

- create the hook scripts in `~/.codex/hooks`
- enable Codex hooks in `~/.codex/config.toml`
- register the notification hooks if they are not already present
- send a test notification

After installation, reload Codex. In VS Code, run `Developer: Reload Window`.

## What Gets Installed

```text
~/.codex/
├── config.toml
└── hooks/
    ├── ntfy-permission.sh
    └── ntfy-stop.sh
```

## How It Works

The installer registers two Codex hooks in `~/.codex/config.toml`:

```toml
[features]
codex_hooks = true

[[hooks.Stop]]
[[hooks.Stop.hooks]]
type = "command"
command = "/Users/you/.codex/hooks/ntfy-stop.sh"
timeout = 10
statusMessage = "Sending ntfy completion notification"

[[hooks.PermissionRequest]]
matcher = "Bash"

[[hooks.PermissionRequest.hooks]]
type = "command"
command = "/Users/you/.codex/hooks/ntfy-permission.sh"
timeout = 10
statusMessage = "Sending ntfy permission notification"
```

Those hook scripts post directly to your topic with `curl`.

## Customizing the Server

By default, the installer uses:

```bash
NTFY_SERVER="https://ntfy.sh"
```

If you run your own `ntfy` server, edit `NTFY_SERVER` near the top of [`hooks-installer.sh`](./hooks-installer.sh) before running it.

## Topic Privacy

`ntfy` topics are public by default, so use something hard to guess. For example:

```text
codex-7f3a92d1
```

## Testing

You can trigger the completion hook manually:

```bash
~/.codex/hooks/ntfy-stop.sh
```

If everything is set up correctly, you should receive a push notification immediately.

## Optional: Install `jq`

`jq` improves how permission request details are formatted.

```bash
brew install jq
```

```bash
sudo apt install jq
```

## Why This Is Useful

This is a tiny setup, but it changes the way Codex feels:

- run tasks and walk away
- handle multiple Codex sessions more comfortably
- only get interrupted when something needs your attention

It makes Codex feel less like a foreground tool and more like an assistant.

## License

MIT
