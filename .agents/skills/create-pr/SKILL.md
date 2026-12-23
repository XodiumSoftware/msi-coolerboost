---
name: create-pr
description: Create GitHub pull requests for msi-coolerboost with the repository's branch and title conventions, a filled pull request template, self-assignment, CI watch, and squash merge. Use when asked to open, create, or land a pull request.
---

# Create a Pull Request

Use this skill when finished work needs to land on `main` in `XodiumSoftware/msi-coolerboost`. It covers branch and title rules, the PR body, verification, the CI watch, and the squash merge.

Only run this workflow when the user has asked for a pull request: that request covers the commit, the push, and the merge it needs.

## Access

- Always pass `--repo XodiumSoftware/msi-coolerboost` to `gh`.
- Verify authentication with `gh auth status`. Creating a PR needs the `repo` scope, which `gh auth login` grants by default.
- In Git Bash on Windows, omit the leading slash in `gh api` endpoints (`gh api repos/...`, not `/repos/...`), or the path is rewritten as a filesystem path.

## Branch and title

- Never open a pull request from `main`. Branch from the current `origin/main`:

  ```bash
  git fetch origin
  git switch -c <type>/<slug> origin/main
  ```

- Name the branch `<type>/<kebab-slug>` with the type matching the change: `feat`, `fix`, `refactor`, `chore`, `docs`, `test`, `ci`, or `deps`. Lowercase words joined by hyphens; no spaces.
- The PR title must be a conventional commit: `<type>(<scope>): <description>`, using one of the types the check allows. A `deps` branch is titled `chore(deps): <description>` or `build(deps): <description>`. The scope is optional; write the description as the sentence that should appear in history. `enforce_pr_title.yml` fails a non-conforming title (except for Renovate and Dependabot PRs) and comments with the expected format.
- Push before creating the PR. `gh pr create` fails with `No commits between main and <branch>` when the branch carries no commits of its own.

## PR body

Follow `.github/pull_request_template.md`:

- `## Description` — one short paragraph or a short bullet list: what changed and why, with file paths in backticks. Ground it in `git diff main...HEAD`, not in memory of the session.
- End the description with `Closes #<number>` when the PR resolves that issue. Use `Part of #<number>` for partial work. Ask for the number if it is unclear; never guess.
- `## How Has This Been Tested?` — keep the four checkboxes and check only what actually ran:
  - `- [x] Unit tests` when a test suite ran,
  - `- [x] Integration tests` when integration-level coverage ran,
  - `- [x] Manual testing` when the change was exercised by hand,
  - `- [x] Other (please describe)` when relying on lint or manifest checks.

  After the list, add one short paragraph naming the exact commands and what was checked by hand. Do not check a box for a check that did not run.
- Draft the body in `.pr-tmp/<slug>.md`, create with `--body-file`, and delete `.pr-tmp` at the end. The directory is gitignored; never commit it.

## Verification

The repository has no build step and no test suite. CI validates the manifests only.

- Run `noctalia plugins lint .` when the Noctalia CLI is available.
- The PR job re-checks `msi-coolerboost/plugin.toml` and `catalog.toml`: required keys, the `<author>/<plugin>` id, at least one `[[widget]]` or service entry, and matching versions between the manifest and the catalog row. Keep both files in sync when the version changes.
- If the CLI is unavailable, say so in the testing paragraph instead of claiming a check that did not run.

## Workflow

1. Check authentication.
2. Confirm the branch and its commits:

   ```bash
   git --no-optional-locks status --short --branch
   git --no-pager log --oneline origin/main..HEAD
   ```

3. Run the verification above.
4. Commit any remaining work on the branch, then push:

   ```bash
   git push -u origin <type>/<slug>
   ```

5. Write the body to `.pr-tmp/<slug>.md`.
6. Create the pull request:

   ```bash
   gh pr create \
     --repo XodiumSoftware/msi-coolerboost \
     --base main \
     --head <type>/<slug> \
     --title "<type>: <description>" \
     --body-file .pr-tmp/<slug>.md \
     --assignee @me
   ```

7. Watch the checks until they finish:

   ```bash
   gh pr checks <number> --watch --interval 20
   ```

8. Finish with the squash merge once every check passes:

   ```bash
   gh pr merge <number> --squash --delete-branch
   ```

   If the user asked to leave the PR open, stop after the checks and report the URL.

9. Delete `.pr-tmp`, update the local checkout, and report the PR URL:

   ```bash
   git switch main
   git pull --ff-only
   git branch -D <type>/<slug>
   git fetch --prune
   ```

Do not create the PR as a draft unless the user asks for one.

## Pitfalls

- A branch with no commits beyond `main` is rejected with `No commits between main and <branch>`; commit and push first.
- A title that is not a conventional commit fails the `enforce_pr_title.yml` check, which leaves an explanatory bot comment. Fix the title, not the branch.
- Never merge with a merge commit; the repository history is squash-only.
- If a check fails, fix it on the same branch and push again. Do not open a second PR.
- `Closes` is a promise: do not add it for an issue the PR only advances.
