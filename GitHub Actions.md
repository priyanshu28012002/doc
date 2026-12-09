#  Testing Locally with `act` and Writing Workflow `.yml` Files

This guide covers two things:

1. Installing **act** and using it to test GitHub Actions on your own machine, without pushing to GitHub.
2. How to write a workflow `.yml` file, with a working C++ (CMake) example.

---

## Part 1: Testing Actions Locally with `act`

### What is `act`?

`act` ([nektos/act](https://github.com/nektos/act)) reads the files in `.github/workflows/` and runs them inside Docker containers that imitate GitHub's runners. You can test a workflow in seconds instead of pushing commits and waiting.

### Requirements

- **Docker**, installed and running. Check with:
    
    ```bash
    docker ps
    ```
    
- A project folder that is a **git repository** (see Troubleshooting).

### Installing act

> **Warning: name clash.** There is an unrelated bioinformatics program, the _Artemis Comparison Tool_, that is also called `act`. On Ubuntu/Debian, `sudo apt install act` installs **that** program, not the GitHub one. If a Java window opens with a "Sanger Institute" logo, or `act --version` prints "Starting ACT with arguments ... Java", you have the wrong one.

**1. Remove the wrong one (if installed):**

```bash
sudo apt remove act
# or, if it came from conda/bioconda:
conda remove artemis
```

**2. Install nektos/act into a folder on your PATH:**

```bash
curl -s https://raw.githubusercontent.com/nektos/act/master/install.sh | sudo bash -s -- -b /usr/local/bin
```

The `-b /usr/local/bin` part matters. Without it, the installer drops the binary into a `./bin` folder in your current directory, and it will not be found as `act`.

Other install methods:

|OS|Command|
|---|---|
|macOS|`brew install act`|
|Windows|`winget install nektos.act` (or use WSL and the Linux command)|

**3. Verify it is the right one:**

```bash
hash -r              # refresh the shell's command cache
which -a act         # list every "act" on your PATH
act --version        # should print: act version 0.2.xx
```

### First run: choosing an image

The first time you run `act`, it asks which Docker image size to use:

|Size|Download|Notes|
|---|---|---|
|Large|~17 GB|Closest to GitHub's runners. Needs ~75 GB free.|
|Medium|~500 MB|**Recommended.** Works with most actions.|
|Micro|<200 MB|Only NodeJS. Fails with many actions.|

Pick **Medium**. The choice is saved in `~/.config/act/actrc` and can be edited later.

### Everyday commands

Run these from the root of your project:

```bash
act -l                               # list all jobs found in .github/workflows/
act                                  # run the "push" event (all workflows)
act pull_request                     # simulate a pull request event
act -j build-test                    # run only one job (by job ID)
act -W .github/workflows/lint.yml    # run only one workflow file
act -n                               # dry run: show what would run, run nothing
act -v                               # verbose output, useful when debugging
```

A successful run ends with:

```
[C++ CI/build-test] 🏁  Job succeeded
```

### Troubleshooting

|Problem|Cause|Fix|
|---|---|---|
|A window opens / Java text appears|Wrong `act` (Artemis) installed|Remove it and reinstall as shown above|
|`repository does not exist` warnings|Folder is not a git repo|`git init && git add . && git commit -m "init"`|
|`cmake: command not found`|The Medium image does not include CMake|Add an install step: `sudo apt-get update && sudo apt-get install -y cmake g++`|
|`CMAKE_CXX_COMPILER: /usr/lib/ccache/c++ is not a full path to an existing compiler`|CMake picked a ccache shortcut|Set `env: CXX: g++` on the configure step|
|Stale or odd CMake errors|A local `build/` folder was copied into the container|`rm -rf build` before running `act`|
|`sudo: command not found`|Container already runs as root|Remove `sudo` from the command|
|Docker permission denied|Your user is not in the docker group|`sudo usermod -aG docker $USER`, then log out and back in|
|Works in `act`, fails on GitHub (or the reverse)|`act` images are close to, but not identical to, GitHub runners|Treat `act` as a fast check; the **Actions** tab on GitHub is the final result|

### Running the same steps without act

If you just want to check that your build and tests pass, run the workflow's commands directly:

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_FLAGS="-Wall -Wextra -Werror"
cmake --build build
ctest --test-dir build --output-on-failure
```

---

## Part 2: How to Write a Workflow `.yml` File

### Where the file goes

```
your-project/
└── .github/
    └── workflows/
        ├── ci.yml
        └── lint.yml
```

- The folder must be named exactly `.github/workflows/` (with the leading dot).
- Files must end in `.yml` or `.yaml`.
- A workflow only exists once the file is committed and pushed. Nothing is created automatically.
- You can have **as many workflow files as you like**. Each runs independently according to its own trigger.

### YAML rules to remember

- Indent with **spaces**, never tabs. Use 2 spaces per level.
- `key: value` pairs. A list item starts with `-` .
- Indentation defines structure. A wrong indent is the most common cause of errors.
- Comments start with `#`.
- Quote values that contain special characters, such as `"*.cpp"` or `"3.10"`.

### The structure of a workflow

```
workflow
 ├── name          (display name)
 ├── on            (what triggers it)
 └── jobs
      └── job-id
           ├── runs-on   (which machine)
           └── steps     (commands, run in order)
```

### A complete, annotated example (C++ / CMake)

```yaml
# Display name shown in the Actions tab
name: C++ CI

# TRIGGERS: when should this workflow run?
on:
  push:
    branches: [main]          # on every push to main
  pull_request:
    branches: [main]          # on every PR that targets main

# JOBS: each job runs on its own fresh virtual machine.
# Jobs in the same file run in parallel unless you use "needs".
jobs:
  build-test:                 # job ID (you choose the name)
    runs-on: ubuntu-latest    # the type of machine

    # STEPS: run in order. If one fails, the job stops and is marked failed.
    steps:
      # Download your repository onto the machine
      - uses: actions/checkout@v4

      # Install tools. GitHub's runners already have cmake/g++;
      # this also makes the workflow work under "act".
      - name: Install tools
        run: sudo apt-get update && sudo apt-get install -y cmake g++

      # Generate build files into ./build
      - name: Configure
        env:
          CXX: g++            # force a specific compiler
        run: cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_FLAGS="-Wall -Wextra -Werror"

      # Compile
      - name: Build
        run: cmake --build build

      # Run tests; a failing test fails the job
      - name: Test
        run: ctest --test-dir build --output-on-failure
```

### Keywords explained

|Keyword|Meaning|
|---|---|
|`name`|Label for the workflow (top level) or for a step (inside `steps`).|
|`on`|The event(s) that start the workflow.|
|`jobs`|Container for all jobs.|
|`runs-on`|Machine type: `ubuntu-latest`, `windows-latest`, `macos-latest`.|
|`steps`|Ordered list of actions or commands.|
|`uses`|Run a prebuilt action, for example `actions/checkout@v4`.|
|`run`|Run a shell command. Use `\|` for several lines.|
|`with`|Inputs passed to a `uses` action.|
|`env`|Environment variables, at workflow, job, or step level.|
|`needs`|Make a job wait for other jobs to succeed first.|
|`if`|Run a job or step only when a condition is true.|
|`strategy.matrix`|Run the same job many times with different values.|

### Common triggers (`on:`)

```yaml
# Push to specific branches
on:
  push:
    branches: [main, develop]

# Pull requests
on:
  pull_request:
    branches: [main]

# Only when certain files change
on:
  push:
    paths:
      - "src/**"
      - "CMakeLists.txt"

# On a schedule (cron, UTC): every day at 02:00
on:
  schedule:
    - cron: "0 2 * * *"

# When you push a version tag like v1.0.0
on:
  push:
    tags: ["v*"]

# Manual button in the Actions tab
on:
  workflow_dispatch:
```

You can combine several triggers in one `on:` block.

### Running multiple lines in one step

```yaml
- name: Build and test
  run: |
    cmake -S . -B build
    cmake --build build
    ctest --test-dir build --output-on-failure
```

### Matrix: test several compilers and build types

```yaml
jobs:
  build-test:
    runs-on: ubuntu-latest
    strategy:
      fail-fast: false              # let all combinations finish
      matrix:
        compiler: [g++, clang++]
        build_type: [Debug, Release]
    steps:
      - uses: actions/checkout@v4
      - name: Configure
        env:
          CXX: ${{ matrix.compiler }}
        run: cmake -S . -B build -DCMAKE_BUILD_TYPE=${{ matrix.build_type }}
      - run: cmake --build build
      - run: ctest --test-dir build --output-on-failure
```

This creates 4 parallel runs (2 compilers x 2 build types). Remember to install `clang` if you use it under `act`.

### Making jobs depend on each other

```yaml
jobs:
  build-test:
    runs-on: ubuntu-latest
    steps:
      - run: echo "building and testing"

  deploy:
    needs: build-test               # waits; skipped if build-test fails
    runs-on: ubuntu-latest
    steps:
      - run: echo "deploying"
```

### Conditions

```yaml
# Only run this step on the main branch
- name: Deploy
  if: github.ref == 'refs/heads/main'
  run: echo "deploying"

# Run this step even if an earlier step failed
- name: Upload logs
  if: always()
  run: echo "collecting logs"
```

### Secrets and variables

Never write passwords, tokens, or API keys in the `.yml` file. Store them in the repo under **Settings > Secrets and variables > Actions**, then reference them:

```yaml
- name: Publish
  env:
    API_TOKEN: ${{ secrets.API_TOKEN }}
  run: ./publish.sh
```

For local testing with `act`, put secrets in a file such as `.secrets` (add it to `.gitignore`) and run:

```bash
act --secret-file .secrets
```

### Saving build outputs (artifacts)

```yaml
- name: Upload binary
  uses: actions/upload-artifact@v4
  with:
    name: app-binary
    path: build/app
```

Artifacts appear on the run's summary page and can be downloaded.

### Static checks job (format and cppcheck)

```yaml
jobs:
  static-analysis:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Install tools
        run: sudo apt-get update && sudo apt-get install -y cppcheck clang-format
      - name: Format check
        run: find src include tests -name '*.cpp' -o -name '*.h' -o -name '*.hpp' | xargs clang-format --dry-run --Werror
      - name: cppcheck
        run: cppcheck --enable=warning,performance,portability --error-exitcode=1 --inline-suppr src include
```

Folders that do not exist in your project (such as `tests`) will make `find` and `cppcheck` fail, so remove them from the commands.

### One file or many?

Multiple files are normal. A common split:

|File|Purpose|Trigger|
|---|---|---|
|`ci.yml`|Build and test|push and pull request|
|`lint.yml`|Formatting and static analysis|pull request|
|`nightly.yml`|Slow or heavy tests|`schedule`|
|`release.yml`|Build and publish a release|version tags|

Benefits: each file stays short, each shows as a separate check on a PR, and secrets can be limited to the file that needs them.

---

## Part 3: Enforcing Quality on `main`

A workflow that only reports failures does not stop bad code from being merged. To block it:

1. On GitHub, go to **Settings > Branches > Add branch protection rule**.
2. Set the branch name pattern to `main`.
3. Enable **Require a pull request before merging**.
4. Enable **Require status checks to pass before merging**, then select your job names (for example `build-test`).

After this, nobody can merge into `main` unless the checks pass.

---

## Quick Workflow Checklist

1. Write `.github/workflows/ci.yml`.
2. Run `act -l` to confirm the job is detected.
3. Run `act` and fix any failures locally.
4. Commit and push to GitHub.
5. Open the **Actions** tab and confirm the run is green.
6. Turn on branch protection so `main` stays clean.

## Useful Links

- act: https://github.com/nektos/act
- act documentation: https://nektosact.com
- GitHub Actions documentation: https://docs.github.com/en/actions
- Workflow syntax reference: https://docs.github.com/en/actions/using-workflows/workflow-syntax-for-github-actions


This workflow checks a Node.js project's dependencies for known security problems. It runs automatically every Monday and can also be started by hand.

## Name and triggers

```yaml
name: Dependency audit
```

The label shown in the Actions tab.

```yaml
on:
  schedule:
    - cron: '0 8 * * 1'
  workflow_dispatch:
```

- `schedule` with `cron '0 8 * * 1'` runs it at **08:00 UTC every Monday**. The five fields are minute, hour, day of month, month, day of week (1 = Monday).
- `workflow_dispatch` adds a manual **Run workflow** button in the Actions tab.
- There is no `push` trigger, so it never runs on commits. That's deliberate: new vulnerabilities appear over time even when your code doesn't change, so a weekly schedule makes sense.

## Permissions and variables

```yaml
permissions:
  contents: read
```

This limits the workflow's token to read-only access to the repo. It's a security best practice (least privilege), because the job only needs to read code.

```yaml
env:
  NODE_VERSION: "24.18.0"
  PNPM_VERSION: "11.15.1"
```

Workflow-wide variables holding exact tool versions. Steps below read them with `${{ env.NODE_VERSION }}`. Pinning exact versions keeps runs reproducible.

## The job

```yaml
jobs:
  audit:
    name: Advisories and installed-package integrity
    runs-on: ${{ vars.CI_RUNNER || 'ubuntu-22.04' }}
    timeout-minutes: 15
```

- `audit` is the job ID, and `name` is the friendly label.
- `runs-on` uses a **repository variable** `CI_RUNNER` if one is set (for example a self-hosted runner). Otherwise it falls back to `ubuntu-22.04`. `||` means "or".
- `timeout-minutes: 15` kills the job if it hangs for more than 15 minutes.

## Steps

```yaml
- uses: actions/checkout@11d5960a...
```

Downloads the repo. The long string is a **commit SHA** instead of a tag like `@v4`. Pinning to a SHA is a supply-chain safety measure: a tag can be moved to malicious code, but a SHA can't.

```yaml
- uses: pnpm/action-setup@fc06bc12...
  with:
    version: ${{ env.PNPM_VERSION }}
    dest: ${{ runner.temp }}/setup-pnpm
```

Installs **pnpm** (a package manager like npm) at the pinned version. `dest` installs it into the runner's temp folder.

```yaml
- uses: actions/setup-node@49933ea5...
  with:
    node-version: ${{ env.NODE_VERSION }}
    cache: pnpm
    cache-dependency-path: ui/pnpm-lock.yaml
```

Installs Node.js at the pinned version. `cache: pnpm` saves downloaded packages between runs, keyed on `ui/pnpm-lock.yaml`, so installs get faster when dependencies haven't changed.

```yaml
- run: flock "${TMPDIR:-/tmp}/pioneer-pnpm-install.lock" pnpm install --frozen-lockfile
  working-directory: ui
```

- `pnpm install --frozen-lockfile` installs the exact versions in the lockfile and **fails if the lockfile is out of date**. It never silently changes versions.
- `flock ... lock` takes a file lock first, so two jobs sharing the same machine (typical on a self-hosted runner) can't run installs at the same time and corrupt each other.
- `working-directory: ui` runs the command inside the `ui/` folder, where the Node project lives.

```yaml
- name: Known advisories in the production dependency tree
  run: pnpm audit --prod --audit-level high
  working-directory: ui
```

Checks the **production** dependencies (`--prod`) against the public vulnerability database. It **fails the job** if it finds any vulnerability rated **high or above**.

```yaml
- name: Known advisories in the full tree
  run: pnpm audit --audit-level critical
  working-directory: ui
```

Checks **all** dependencies, including dev tools. It is more lenient and fails only on **critical** findings, since dev-only packages aren't shipped to users.

## Summary

Every Monday, or on demand, it installs the UI's dependencies from the lockfile and fails if known vulnerabilities are found. Production code is held to a stricter standard (high+) than dev tooling (critical only). A failed run shows red in the Actions tab, which is your alert.

## Possible improvements

- It only fails on findings and doesn't notify anyone. You may want an email or Slack alert on failure (for example with `if: failure()` and a notify step).
- `pnpm audit` only covers advisories in the npm registry's database, not other languages.