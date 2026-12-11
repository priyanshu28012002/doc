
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

# hook.sh

`hook.sh` is a script your shell **sources** (loads into itself) when a terminal starts. It is never run as a separate program. That matters because it sets up things that must live inside your shell: a function, a trap and a key binding. A separately run script would set them up in its own process and lose them on exit.

Names below are the ones from your renamed version (`cmdtrail`).

## 1. Where the program is

```bash
__CMDTRAIL_BIN="${CMDTRAIL_BIN:-$HOME/.local/bin/cmdtrail}"
```

- This stores the path of the `cmdtrail` program.
- `${CMDTRAIL_BIN:-...}` means: use the environment variable `CMDTRAIL_BIN` if it's set, otherwise use `~/.local/bin/cmdtrail`.
- Setting `CMDTRAIL_BIN` lets you test a freshly built binary without installing it.
- The `__` prefix keeps these names from clashing with your own variables.

## 2. Which shell is running

```bash
if [ -n "$BASH_VERSION" ]; then
   ...
elif [ -n "$ZSH_VERSION" ]; then
   ...
fi
```

Bash sets `BASH_VERSION` and zsh sets `ZSH_VERSION`. Each shell has different hook features, so the file has one section per shell.

## 3. Bash: the logging function

```bash
__cmdtrail_last_num=""
__cmdtrail_hook() {
    local rc=$?
    local entry num cmd
    entry=$(HISTTIMEFORMAT= builtin history 1)
    read -r num cmd <<< "$entry"
    if [ -n "$cmd" ] && [ "$num" != "$__cmdtrail_last_num" ]; then
        __cmdtrail_last_num=$num
        "$__CMDTRAIL_BIN" "$cmd" 2>/dev/null
    fi
    return $rc
}
```

Line by line:

- **`local rc=$?`:** `$?` is the exit status of your previous command. It's saved first and returned at the end, so the hook doesn't disturb `$?` or prompts that show it.
- **`builtin history 1`:** asks bash for its most recent history entry, which is the line you just typed. Bash adds a line to its history before running it, which is why this works. `builtin` makes sure your own alias or function named `history` can't interfere.
- **`HISTTIMEFORMAT=`:** a one-time empty setting for that call, so no timestamp gets added to the output.
- **Output shape:** the entry looks like `412 ssh user@server`. `read -r num cmd` puts the first word (`412`) in `num` and everything after it in `cmd`.
- **The `if`:** logs only when there is a command and its history number differs from the last one logged.
- **`2>/dev/null`:** any error from `cmdtrail` is hidden, so a problem never spams your terminal.

**Why the number check?** Both triggers below can call this function for the same command. The history number is how it knows it has already logged that one. This also explains the `HISTCONTROL` limits:

- With `ignoredups`, a repeated command isn't added to history, so the number doesn't change and it isn't logged.
- With `ignorespace`, the line isn't added at all, so `history 1` still shows the older entry, which was already logged.

## 4. Bash: when the function is called

**Trigger A: the DEBUG trap (command start)**

```bash
case $- in *i*) [ -z "$(trap -p DEBUG)" ] && trap '__cmdtrail_hook' DEBUG ;; esac
```

- **`trap ... DEBUG`:** bash runs the function before every simple command. This is why `ssh`, `vim` or `top` is saved the moment you press Enter, not after they end.
- **`case $- in *i*)`:** `$-` holds the shell's flags, and `i` means interactive. This stops scripts and non-interactive shells from setting up the trap.
- **`[ -z "$(trap -p DEBUG)" ]`:** only sets the trap if nobody else already has one. Other tools that use a DEBUG trap (some prompt themes, `bash-preexec`) are left alone, and cmdtrail falls back to Trigger B.

**Trigger B: PROMPT_COMMAND (prompt returns)**

```bash
case ";${PROMPT_COMMAND};" in
    *";__cmdtrail_hook;"*) ;;
    *) PROMPT_COMMAND="__cmdtrail_hook${PROMPT_COMMAND:+;$PROMPT_COMMAND}" ;;
esac
```

- `PROMPT_COMMAND` is a command bash runs before each prompt is drawn.
- The `case` checks whether the hook is already in it, so loading `hook.sh` twice doesn't add it twice. Wrapping the value in `;` makes the match exact.
- `${PROMPT_COMMAND:+;$PROMPT_COMMAND}` keeps whatever was already there and adds it after the hook.

## 5. Bash: the Ctrl+F search

```bash
__cmdtrail_search() {
    local sel
    sel=$(tac "$HOME/.command_history.txt" 2>/dev/null | awk '!seen[$0]++' |
          fzf --height 40% --reverse --prompt='history> ' --query="$READLINE_LINE")
    if [ -n "$sel" ]; then
        READLINE_LINE=$sel
        READLINE_POINT=${#sel}
    fi
}
case $- in *i*) bind -x '"\C-f": __cmdtrail_search' ;; esac
```

- **`tac`:** prints the file bottom to top, so the newest commands come first.
- **`awk '!seen[$0]++'`:** prints each line only the first time it appears. Since the newest comes first, you see the latest copy of each command and no duplicates.
- **`fzf`:** shows the list and returns the line you pick. `--height 40%` draws it in the bottom 40% of the terminal, and `--reverse` puts the search box on top. `--query="$READLINE_LINE"` starts with whatever you'd already typed.
- **`$(...)`:** captures what `fzf` prints into `sel`. The list itself is drawn on the terminal directly, not through the pipe, so it still shows up.
- **`READLINE_LINE` and `READLINE_POINT`:** these are special variables bash provides inside a `bind -x` function. They are the text on your prompt and the cursor position. Setting them changes your prompt, which is how the command lands there without running.
- **Pressing Esc or having no `fzf`:** `sel` stays empty, so your prompt is left unchanged. If the history file doesn't exist, the `2>/dev/null` hides the error.
- **`bind -x '"\C-f": ...'`:** ties Ctrl+F to the function. This replaces Ctrl+F's default job of moving the cursor one character right (the Right arrow still does that).

## 6. Zsh

```bash
autoload -Uz add-zsh-hook
__cmdtrail_preexec() { "$__CMDTRAIL_BIN" "$1" 2>/dev/null; }
add-zsh-hook preexec __cmdtrail_preexec
```

- zsh has a built-in `preexec` hook that runs just before each command and receives the command line as `$1`. There is no history-number trick needed, and it already fires at command start.
- The `;` before `}` is the missing character that caused the first syntax error in this file.

The zsh search works the same way, with zsh's own names:

```bash
zle -N __cmdtrail_search
bindkey '^F' __cmdtrail_search
```

- `BUFFER` and `CURSOR` replace `READLINE_LINE` and `READLINE_POINT`.
- `zle -N` registers the function as a key widget, and `bindkey` ties it to Ctrl+F.
- `zle reset-prompt` redraws the prompt after `fzf` closes.

## Summary

|Piece|Shell|Purpose|
|---|---|---|
|`__cmdtrail_hook`|bash|Logs the newest history entry once|
|DEBUG trap|bash|Calls the hook at command start|
|`PROMPT_COMMAND`|bash|Backup call when the prompt returns|
|`preexec`|zsh|Calls cmdtrail before each command|
|`__cmdtrail_search` + Ctrl+F|both|`fzf` over the history file, result onto the prompt|

I tested the bash logging (including a long-running command) and the search function with a stand-in for `fzf`. I couldn't test the zsh section or the real `fzf` window on my side, so check those on your machine.