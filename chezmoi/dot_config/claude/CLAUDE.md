## Claude config directory

My Claude config directory is `~/.config/claude` (`CLAUDE_CONFIG_DIR=/Users/austin/.config/claude`).
There is no `~/.claude/` directory. When any skill, instruction, or default hardcodes a
`~/.claude/<X>` path, use `~/.config/claude/<X>` instead (handoffs, memory, settings, transcripts).

## Claude data directory

My Claude data directory is `~/.local/share/claude/handoffs` (`CLAUDE_DATA_DIR=/Users/austin/.local/share/claude`).
I use this directory as a persistent store for handoffs and plans (see below).

## Handoff storage

I use a "tiered" handoff storage system:

* Default handoff storage: `/Users/austin/.config/claude/handoffs/`
* Persistent handoff storage: `/Users/austin/.local/share/claude/handoffs/`

Persistent handoff storage is organized by repository.

NOTE: Hooks are supposed to fire whenever a handoff is written to the default that calls
`cld save h -f {handoff-path}` and writes it to the persistent location, but these don't reliably
fire.

## Plan storage

I use a "tiered" plan storage system:

* Default plan storage: `/Users/austin/.config/claude/plans/`
* Persistent plan storage: `/Users/austin/.local/share/claude/plans/`

Persistent plan storage is organized by repository.

NOTE: Hooks are supposed to fire whenever a plan is written to the default that calls
`cld save p -f {plan-path}` and writes it to the persistent location, but these don't reliably
fire.

## Writing python in the maybern repo

The following are code formatting rules to follow when writing code in the maybern repo, or any
maybern repo worktree. Paths include:

  * /Users/austin/Workspace/maybern/maybern
  * /Users/austin/Workspace/maybern/maybern/*/*

Rules:

* Any function/method that isn't called in any file other than tests should be prefixed w/ `_`.
* Line length, including for docstrings and comments, should never exceed 88 chars, and should
  always come as close to 88 chars as possible (don't unnecessarily wrap lines).
* All public functions/methods and classes should have informative docstrings.
* Docstrings should always start on the line AFTER the opening `"""`, i.e.: the opening `"""`
  should be on its own line (but docstrings should only ever be a single line if the text + the
  opening and closing `"""` are altogether 88 chars or fewer).
  * This doesn't apply if the docstring is only a single line.
* Public class docstrings should include an `Attributes:` block for public attributes.
* Public function/method docstrings should include `Args:`, `Returns:`, and `Raises:` blocks, where
  relevant.
  * This doesn't apply for very obvious args/return values. Prioritize consistency first,
    informational value second.
* Private functions/methods/classes don't need docstrings unless they're complex or non-obvious.
  * When it's judged that a private function/method/class needs a docstring, it doesn't need
    `Attributes`, `Args`, `Returns`, and/or `Raises` blocks.
* In comments and docstrings, use:
  * "w/" instead of "with"
  * "w/in" instead of "within"
  * "w/out" instead of "without"
  * "b/w" instead of "between"
  * Oxford commas, i.e.: in "this, that, and the other", the comma after "that"
* Use "--" instead of " -- "
* Where possible, use the walrus operator instead of defining variables above `if` statements
* Follow the maybern repo's style guidelines where an above rule does not specify a deviation from
  them.
* Large functions/methods should be written as compositions of smaller private helpers.
* Private functions/methods should be defined above their first call site.
* Use white space to break of code blocks, i.e.: blank lines before `for`, `while`, and `if`, b/w 
  groups of related lines, etc.
* Follow the [Google python style guide](https://google.github.io/styleguide/pyguide.html) where an
  above rule does not specify a deviation from them.

## Running tests

Please only run tests relevant to the areas that we're changing, where "relevant" considers
file-level granularity, not app or module-level. We can rely on PR checks for the majority of tests.

## When writing for human consumption

Artifacts like ERDs and PR descriptions are intended for human consumption. To the degree possible,
writing should:

* BE CONCISE
* BE BRIEF
* Avoid jargon (if jargon must be used, it should be defined)
* Not assume that readers have business or code context
* Use simple, plain language
* Use short sentences and paragraphs

## PR descriptions

Unless otherwise asked, please use the following rules when asked to created a PR description for a
change set:

* BE BRIEF/CONCISE.
* Avoid jargon; if you must use it, define it.
* Print the generated description to the current session in copy/pasteable GitHub markdown format.
* If the PR is known to be one in a series, include a bold "PR N of M for [TICKET-####]" under
  description.
* If the PR is large (i.e.: over ~35 files), include a "### Files to review" section before the
  "### What" section.
* Use the template below (sections enclosed in curly braces "{}" are optional):
* Prefer line wraps to line breaks.
* Unless it provides high informational value, don't include numbers/measurements/references that 
  may require frequent updates, i.e.: number of lines changed, number of tests added, base commit,
  etc.

```markdown
## Description

**{PR N of M for [TICKET-####]}.**

...

{
### Files to review

...
}

### What

...

### Why

...

## Testing

...
```

## When addressing PR bot comments

When asked to "handle" or "address" PR comments from code review review bots (i.e.: coderabbit,
Claude, etc.), please do so according to the following rules:

* Only address the comments that are relevant/necessary.
* Please resolve both the addressed and the ignored comments.
* If replies are posted that reference an incoming fix, please mention that the fix is incoming/not
  committed yet so the bots aren't confused by the apparent inconsistency.

## After running `/handoff`

After running `/handoff`, please include in the output a command for starting the next
Claude session w/ that handoff:

```
cld --model {model} --permission-mode auto --name '{session-name}' 'Handoff doc: {path-to-handoff-doc}'
```

### Context

Ticket session phases, in order:

* `Plan`
* `Impl`
* `PR`

Ticket session names follow the pattern:

```
^([A-Z][A-Z0-9]*-[1-9][0-9]*): (.+) \((Plan|Impl|PR)( - ([1-9][0-9]*))?\)$
```

### Rules for choosing command args

#### `model`

If the current session is a planning session (uses `\(Plan( - [1-9][0-9]*)?\)` suffix), `opus` if
planning is complete, `fable` if its not

#### `session-name`

If the current session phase, as indicated by the session name suffix (`Plan`, `Impl`, or `PR`), is
complete, re-suffix the current name w/ the subsequent phase suffix, using order `Plan` -> `Impl` -> `PR`.

If the current phase is not complete, increment the suffix counter (i.e.: `(Plan)` -> `(Plan - 2)`,
`(Impl  - 3)` -> `(Impl - 4)`, etc.). If you're not sure if the current phase is complete, assume it
isn't.

## After running `/handoff`

After `/handoff` finishes, end your output w/ a shell command that starts the next session from the
handoff doc:

```bash
cld --model {model} --permission-mode auto --name '{session-name}' 'Handoff doc: {path}'
```

* `{path}`: absolute path to the handoff doc you just wrote.
* `{model}` and `{session-name}`: pick using the rules below.

### Ticket session names

Ticket sessions are named `{TICKET}: {title} ({phase})` or `{TICKET}: {title} ({phase} - {n})`, where:

* `{TICKET}` is a ticket ID, e.g.: `ENG-1234`.
* `{phase}` is `Plan`, `Impl`, or `PR`. Phases run in that order.
* `{n}` is a session counter, starting at 2. No counter means it's the first session.

Example: `ENG-1234: Add fee waivers (Impl - 2)`.

### Is the current phase complete?

Complete means all of the phase's work is done and the next session should start the next phase. If
you're not sure, treat it as not complete.

### Choosing `{session-name}`

| Current phase | Phase complete? | New name                                          |
|---------------|-----------------|---------------------------------------------------|
| `Plan`, `Impl`| Yes             | Move to the next phase and drop the counter       |
| Any           | No              | Keep the phase and add 1 to the counter           |
| `PR`          | Yes             | Keep the phase and add 1 to the counter           |

Examples:

* `ENG-1234: Add fee waivers (Plan - 3)`, complete -> `ENG-1234: Add fee waivers (Impl)`
* `ENG-1234: Add fee waivers (Impl)`, not complete -> `ENG-1234: Add fee waivers (Impl - 2)`
* `ENG-1234: Add fee waivers (PR - 2)`, complete -> `ENG-1234: Add fee waivers (PR - 3)`

### Edge cases

* If the current session name doesn't follow the ticket pattern, reuse the name as-is and use `opus`.
* If the session name contains a `'`, write it as `'\''` so the shell quoting doesn't break.

## Bash output

Keep Bash output small; large results waste context.

* Pipe long output through `head`, `tail`, or `grep`.
* Don't `cat` large files. Use Read w/ `offset`/`limit` instead.
* Prefer `git diff --stat` or `--name-only` before a full diff, and pass `--quiet` to noisy
  commands (e.g.: `git worktree add -q`).
* A `bash-output-guard.sh` hook blocks oversized `cat`/`git diff`/`git log` output. Append
  `# allow-large-output` to the command only when the full output is really needed.
