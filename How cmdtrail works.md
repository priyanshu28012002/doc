
cmdtrail saves every command you type in the terminal to one plain text file, `~/.command_history.txt`, and lets you search it with Ctrl+F.

No background program runs. Your shell calls a tiny program for a split second each time you press Enter, and that program exits.

## Folder structure

```
cmdtrail/
├── CMakeLists.txt        Build instructions for the C++ program
├── LICENSE               MIT license
├── README.md             Install and usage guide
├── assets/
│   ├── cmdtrail-banner.svg   Banner shown in the README
│   └── cmdtrail-banner.png   Same banner, for GitHub's social preview
├── docs/
│   └── HOW_IT_WORKS.md       This file
├── scripts/
│   ├── hook.sh           Loaded by your shell; sends each command to cmdtrail
│   ├── install.sh        Builds and installs everything, edits ~/.bashrc
│   └── uninstall.sh      Removes the hook and the program
└── src/
    └── cmdtrail.cpp      The program that writes a command to the history file
```

## What each part does

|File|Role|
|---|---|
|`src/cmdtrail.cpp`|Takes a command as its argument and appends it as one line to `~/.command_history.txt`.|
|`CMakeLists.txt`|Tells CMake how to compile `cmdtrail.cpp` into the `cmdtrail` program.|
|`scripts/hook.sh`|Runs inside your shell. Calls `cmdtrail` for each command, and adds the Ctrl+F search.|
|`scripts/install.sh`|Compiles, copies files into place, and adds one block to your shell startup file.|
|`scripts/uninstall.sh`|Takes that block and the copied files out again. Your history file is kept.|

## What install.sh puts on your system

|Location|Content|
|---|---|
|`~/.local/bin/cmdtrail`|The compiled program|
|`~/.local/share/cmdtrail/hook.sh`|A copy of the hook script|
|`~/.bashrc` (and `~/.zshrc` if zsh is installed)|One block that loads the hook|
|`~/.command_history.txt`|Created the first time a command is saved|

The block added to `~/.bashrc` looks like this:

```bash
# >>> cmdtrail >>>
[ -f "/home/<you>/.local/share/cmdtrail/hook.sh" ] && . "/home/<you>/.local/share/cmdtrail/hook.sh"
# <<< cmdtrail <<<
```

The installer checks for this block first, so running it twice does not add it twice.

## What happens when you type a command

```
open terminal
   └─ shell reads ~/.bashrc
        └─ loads hook.sh  (registers the hook, binds Ctrl+F)

type "ssh user@server" and press Enter
   └─ hook.sh calls:  cmdtrail "ssh user@server"
        └─ cmdtrail opens ~/.command_history.txt
             ├─ locks the file (so two terminals cannot mix lines)
             ├─ appends  "ssh user@server\n"
             └─ exits
   └─ the command then runs as normal
```

### In bash

- The hook is registered two ways: a `DEBUG` trap (runs when a command **starts**) and `PROMPT_COMMAND` (runs when the prompt comes back).
- The trap is why long-running commands like `ssh`, `vim` or `top` are saved at once, not after you leave them.
- The hook reads bash's own history number and logs a command only once, even though it can be called twice.
- If another tool already uses a `DEBUG` trap, cmdtrail does not replace it and falls back to `PROMPT_COMMAND`.

### In zsh

- The hook uses `preexec`, which runs just before each command, so no extra steps are needed.

## What cmdtrail.cpp does, step by step

1. If it was given no command, it exits.
2. It joins its arguments into one line.
3. It turns tabs, newlines and carriage returns into spaces, so one command is always one line.
4. It skips commands that are empty or only spaces.
5. It finds your home folder from the system user database, falling back to `$HOME`.
6. It opens `~/.command_history.txt` for appending, creating it with permission `600` (only you can read it).
7. It takes a file lock, writes the line, releases the lock, and exits.

## How Ctrl+F search works

1. You press Ctrl+F. The hook runs `fzf` (a search list) over the history file.
2. The file is read newest first, with repeated commands hidden.
3. Anything already typed on your prompt becomes the starting search text.
4. You type to filter and press Enter.
5. The chosen command is placed on your prompt. It does **not** run, so you can edit it first.
6. Esc closes the list without changing your prompt.

If `fzf` is not installed, Ctrl+F does nothing and the terminal keeps working normally. The installer offers to install it.

## Resource use

- Nothing runs between commands, so there is no background CPU or memory use.
- Each command costs about a millisecond.
- The history file grows by one line per command and is never trimmed.

## Limits

- Only terminals opened **after** installing are logged.
- Commands run as another user (`sudo -u`, `su`) go to that user's home, not yours.
- Commands typed inside an `ssh` session run on the other machine, so they are logged there only if cmdtrail is installed there too.
- Bash with `HISTCONTROL=ignorespace` skips commands that start with a space, and with `ignoredups` skips a command repeated twice in a row.
- Passwords or tokens written in a command line are saved as plain text. Keep the file private.