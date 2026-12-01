# Contributing to Taffy

Contributions of all shapes and sizes are welcome, encouraged, and greatly appreciated! Not sure where to start? [Learn how here!](https://makeapullrequest.com)

For all contributions, you'll need a [free GitHub account](https://github.com/join).

## Bug Reports / Feature Requests

Please include all of the following information in your ticket:

- CFML Platform and version (e.g. Adobe ColdFusion 9.0.2, or Lucee 4.5.0)
- Java version (look it up in Lucee/CF Administrator, or do `java -version` at the command line)
- Taffy version (for bugs)

## Documentation

Documentation is in the `/docs` folder.

- When fixing a bug for an existing version, if it necessitates a docs update, be sure to update the correct version's markdown file.
- When adding a new feature, make the appropriate updates to `@next.md`. This file will be used to generate the new version file at release time.

✨ There's no such thing as perfect documentation! It can never be thorough enough, nor ever perfectly organized. If you find something confusing or outdated, please be so kind as to file a bug report for it, if you can't or won't fix it. (Yes, documentation bugs!)

## Code

All new development is done against the `main` branch. When you want to make a change and submit it for the Bleeding Edge Release (BER), do the following:

1. [Fork the project](https://github.com/atuttle/Taffy/fork_select)
1. Clone to your local machine: `git clone https://github.com/YOUR-GITHUB-USERNAME/Taffy.git`
1. Create a topic branch for your changes: `git checkout -b BRANCH_NAME`
1. Make your changes and commit them.
1. Push your changes back to your fork. `git push -u origin BRANCH_NAME`
1. Send a pull request ([Learn how here!](https://makeapullrequest.com))

- Please make sure you select `atuttle/main` as the destination branch

### Commit messages and PR titles

Use [Conventional Commits](https://www.conventionalcommits.org/en/v1.0.0/)
for PR titles, and **squash merge** so the title becomes the commit subject.
Keep that subject when confirming the squash commit. An optional scope is
allowed, for example `fix(dashboard): handle missing headers`.

| PR title | Release bump (from 4.0.0) |
| --- | --- |
| `fix: handle missing headers` | Patch: 4.0.1 |
| `feat: add a request hook` | Minor: 4.1.0 |
| `feat!: remove deprecated support` | Major: 5.0.0 |

`!` marks a breaking change on any type. A `BREAKING CHANGE:` footer in the
final commit message also requests a major bump. Use `docs:`, `test:`, `ci:`,
`chore:`, `build:`, `style:`, `refactor:`, `perf:`, or `revert:` as appropriate;
`perf:` also requests a patch. Non-breaking maintenance commits such as `docs:`
and `chore:` do not create a release on their own. The PR title check replaces
the old `Semver-Major`, `Semver-Minor`, and `Semver-Patch` labels.

### Releases

Release Please runs on pushes to `main` and maintains one release PR. It uses
the `simple` strategy: `version.txt`, `box.json`, `package.json`, the marked
version line in `core/api.cfc`, and `.release-please-manifest.json` advance
together. `CHANGELOG.md` supplies the generated release notes. Do not bump
these versions by hand during normal development.

The workflow also snapshots `docs/@next.md` into `docs/<version>.md` and updates
the docs index **on the release PR branch**. Keep writing new documentation in
`docs/@next.md`; inspect the generated snapshot alongside the version changes.
An open release PR refreshes even when subsequent commits only change docs.
It stays in draft during updates and becomes ready only after the docs snapshot
is pushed. A failed snapshot leaves the PR in draft; rerun the workflow to retry.

To release:

1. Wait for the Release Please workflow to finish and mark the release PR ready.
2. Approve the release PR's workflow runs if GitHub requests approval for
   changes created with `GITHUB_TOKEN`, then wait for checks to pass.
3. Review its version, changelog, and docs snapshot. Squash merge the release
   PR when ready, preserving its generated title and release metadata.
4. The next workflow run creates `vX.Y.Z` and a GitHub release with those notes.
   GitHub provides ZIP and tar.gz downloads of the tagged source automatically.

There is no package build, custom archive upload, npm/ForgeBox publication, or
tweet step. If a workflow run fails, rerun it from Actions (or manually run
Release Please against `main`). The repository must allow GitHub Actions to
create pull requests under Settings → Actions → General; no deploy key is used.
If branch protection requires the old semver-label check, replace that required
check with `Conventional PR title` in the repository settings.

The migration starts at the existing `v4.0.0` release, commit
`b5ed8080de49e3dab1c44d083942b02e275b3129`. The manifest and all version files
start at `4.0.0`, correcting the stale `3.8.0` in `package.json`.
`bootstrap-sha` excludes earlier history from the first generated changelog;
Release Please ignores it after its first release. Older commits without
Conventional Commit messages are not retroactively classified.

### Styling changes

Taffy uses LessCSS to style the dashboard and documentation. To compile changes to `dash.less`, you'll need to have Node.js/npm installed.

1. From the root of your Taffy clone, run `npm ci` to install the dependencies for compiling LessCSS to CSS.
1. Then run `npm run less`. This will compile the latest `dash.less` and update `dash.css`.

### Tests

Please include test cases for anything you add or change. Install [CommandBox](https://www.ortussolutions.com/products/commandbox), then run:

```sh
box install
box server start cfengine=adobe@2021 port=8080
box testbox run runner=http://localhost:8080/tests/runner.cfm
box server stop
```

Use the server's actual port in the runner URL. The suite uses TestBox 6.5, which requires ACF 2021+. The test matrix targets Taffy 5.0.0's minimum ACF version; support for ACF 2016 and 2018 will be removed in that release.

Keep the CommandBox server running to run the dashboard and docs browser tests. From the repository root, with Node.js 20 or newer installed, run:

```sh
cd tests/browser
npm ci
npx playwright install chromium
npm test
```

Playwright uses `http://localhost:8080` by default. Set `TAFFY_TEST_BASE_URL` to the server's URL for another port, for example `TAFFY_TEST_BASE_URL=http://localhost:8085 npm test`. On Linux, use `npx playwright install --with-deps chromium` if you need system dependencies. Open the local HTML report with `npx playwright show-report`. A failed CI job uploads the Playwright report, traces, and screenshots under `playwright-<engine>`.

GitHub Actions runs the suite on Lucee 5–8 and ACF 2021/2023/2025. Use Java 11 for ACF 2021 and Lucee 5–7, Java 17 for ACF 2023, and Java 21 for ACF 2025 and Lucee 8. The existing `start:lucee5`, `start:lucee6`, and `start:lucee7` scripts and their matching `test:`/`stop:` scripts also work locally.

For Lucee 7/8, follow the workflow's CFConfig workaround before starting the server: uninstall the system `commandbox-cfconfig` module and create a `taffy` symlink to the repository root so `taffy.core.api` can resolve.

Please [report any errors or failures as bugs](https://github.com/atuttle/Taffy/issues), and be sure to include relevant platform information.
