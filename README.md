# clipslot

Dual-slot X11 clipboard engine (`Image` + `Text`) for atomic pasting into Firefox (Gecko) and web chats using standard **`Ctrl+V`**.

## Why `clipslot`?
An indispensable tool when debugging complex applications with AI chats. Instead of juggling windows and manually pasting screenshots and terminal logs one by one, `clipslot` lets you send both the visual state of your UI/debugger and the full terminal trace into an AI chat in a single **`Ctrl+V`** keystroke.

## How It Works
- Stores two independent RAM-backed slots in `/dev/shm/clipslot/` (`image.png` and `text.txt`).
- Runs a lightweight `python-xlib` background daemon (`clipslot daemon`) that passively grabs `Ctrl+V` (`XGrabKey`).
- When **`Ctrl+V`** is pressed inside **Firefox** and both slots are populated, `clipslot` atomically pastes the image (`Gtk.Clipboard`), inserts a soft newline (`Shift+Return`), and pastes the text, then clears the slots.
- When fewer than two slots are populated, the daemon releases the key grab completely so native `Ctrl+V` in Firefox and other apps works untouched.

## Installation
```bash
git clone https://github.com\{GH_USER\}/clipslot.git
cd clipslot
./install.sh
```

## CLI Usage
```bash
clipslot text "Hello from terminal"   # Load string into text slot
echo "log output" | clipslot text -   # Load from stdin
clipslot img /tmp/screenshot.png      # Load PNG into image slot
clipslot status                       # Check daemon and slot sizes
clipslot clear                        # Empty both slots
clipslot paste [--keep]               # Manual trigger (can bind to F9)
man clipslot                          # Open manual page
```

## External Program Integration
Any script or tool can either invoke the CLI (`clipslot img ...`, `clipslot text ...`) or write directly to `/dev/shm/clipslot/image.png` and `/dev/shm/clipslot/text.txt`.
