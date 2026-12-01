const assert = require('node:assert/strict');
const { execFileSync } = require('node:child_process');
const { mkdtempSync, mkdirSync, readFileSync, writeFileSync, rmSync } = require('node:fs');
const { tmpdir } = require('node:os');
const { resolve, join } = require('node:path');
const { test } = require('node:test');
const { runInNewContext } = require('node:vm');
const { Manifest, setLogger } = require('release-please');

setLogger({ info() {}, warn() {}, error() {}, debug() {}, trace() {} });
const root = process.cwd();
const read = path => readFileSync(join(root, path), 'utf8');
const config = JSON.parse(read('release-please-config.json'));
const baseline = config['bootstrap-sha'];

function fakeGitHub(messages) {
  const commits = messages.map((message, i) => ({
    sha: String(i + 1).repeat(40), message, files: ['core/api.cfc'],
  }));
  return {
    repository: { owner: 'atuttle', repo: 'Taffy', defaultBranch: 'main' },
    async getFileJson(path) {
      if (path === '.release-please-manifest.json') return { '.': '4.0.0' };
      return JSON.parse(read(path));
    },
    async getFileContentsOnBranch(path) {
      const parsedContent = read(path);
      return { parsedContent, content: Buffer.from(parsedContent).toString('base64') };
    },
    async *releaseIterator() {
      yield { tagName: 'v4.0.0', sha: baseline, notes: 'Existing release' };
    },
    async *mergeCommitIterator() {
      yield* commits;
      yield { sha: baseline, message: 'Existing 4.0.0 release', files: [] };
      yield { sha: 'f'.repeat(40), message: 'feat!: already released change', files: ['core/api.cfc'] };
    },
    async *pullRequestIterator() {},
  };
}

test('migration starts at the published v4.0.0 with all versions synchronized', () => {
  assert.equal(execFileSync('git', ['rev-parse', 'v4.0.0^{}'], { cwd: root, encoding: 'utf8' }).trim(), baseline);
  const version = read('version.txt').trim();
  for (const file of ['box.json', 'package.json']) {
    assert.equal(JSON.parse(read(file)).version, version);
  }
  assert.equal(JSON.parse(read('.release-please-manifest.json'))['.'], version);
  assert.ok(read('core/api.cfc').includes(`local._taffy.version = "${version}"; // x-release-please-version`));
});

for (const [message, expected] of [
  ['fix: handle missing headers', '4.0.1'],
  ['feat: add a request hook', '4.1.0'],
  ['feat!: remove deprecated support', '5.0.0'],
  ['fix: change behavior\n\nBREAKING CHANGE: remove old behavior', '5.0.0'],
]) {
  test(`${message.split('\n')[0]} proposes ${expected} and matching release metadata`, async () => {
    const github = fakeGitHub([message]);
    const manifest = await Manifest.fromManifest(github, 'main');
    const candidates = await manifest.buildPullRequests();
    assert.equal(candidates.length, 1);
    const candidate = candidates[0];
    assert.equal(candidate.draft, true, 'new release PRs stay unmergeable until their docs are ready');
    assert.equal(candidate.headRefName, 'release-please--branches--main');
    assert.equal(candidate.version.toString(), expected);
    const contents = new Map(candidate.updates.map(update => [
      update.path, update.updater.updateContent(read(update.path)),
    ]));
    assert.equal(contents.get('version.txt').trim(), expected);
    for (const file of ['box.json', 'package.json']) {
      assert.equal(JSON.parse(contents.get(file)).version, expected);
    }
    assert.equal(JSON.parse(contents.get('.release-please-manifest.json'))['.'], expected);
    assert.ok(contents.get('core/api.cfc').includes(`local._taffy.version = "${expected}"; // x-release-please-version`));
    assert.ok(contents.get('CHANGELOG.md').includes(`v4.0.0...v${expected}`));
    assert.ok(!contents.get('CHANGELOG.md').includes('already released change'));

    github.pullRequestIterator = async function* (branch, state) {
      assert.equal(branch, 'main');
      assert.equal(state, 'MERGED');
      yield {
        number: 1, title: candidate.title.toString(), body: candidate.body.toString(),
        labels: candidate.labels, headBranchName: candidate.headRefName,
        baseBranchName: 'main', sha: 'a'.repeat(40), mergeCommitOid: 'a'.repeat(40), files: [...contents.keys()],
      };
    };
    const releases = await manifest.buildReleases();
    assert.equal(releases.length, 1);
    assert.equal(releases[0].tag.toString(), `v${expected}`);
    assert.equal(releases[0].sha, 'a'.repeat(40));
    assert.ok(releases[0].notes.includes(message.split('\n')[0].split(': ')[1]));
    assert.ok(!releases[0].draft);
    assert.ok(!releases[0].prerelease);
  });
}

test('non-breaking maintenance alone does not propose a release', async () => {
  const manifest = await Manifest.fromManifest(fakeGitHub(['docs: clarify setup', 'chore: update tooling']), 'main');
  assert.deepEqual(await manifest.buildPullRequests(), []);
});

test('an open release PR refreshes even when only maintenance or docs change', async () => {
  const github = fakeGitHub(['fix: handle missing headers', 'docs: clarify the hook']);
  const manifest = await Manifest.fromManifest(github, 'main');
  const [candidate] = await manifest.buildPullRequests();
  const existing = {
    number: 42, title: candidate.title.toString(), body: candidate.body.toString(),
    labels: candidate.labels, headBranchName: candidate.headRefName, baseBranchName: 'main', files: [],
  };
  github.pullRequestIterator = async function* (branch, state) {
    if (state === 'OPEN') yield existing;
  };
  let refreshed = false;
  github.updatePullRequest = async (number, proposed, baseBranch) => {
    assert.equal(number, existing.number);
    assert.equal(proposed.headRefName, existing.headBranchName);
    assert.equal(baseBranch, 'main');
    refreshed = true;
    return existing;
  };
  assert.deepEqual(await manifest.createPullRequests(), [existing]);
  assert.ok(refreshed, 'refresh the release branch so the workflow can snapshot the latest docs');
});

for (const version of ['4.1.0', '5.0.0']) {
test(`release docs for ${version} are versioned, linked, refreshed, and safe to rerun`, t => {
  const directory = mkdtempSync(join(tmpdir(), 'taffy-release-'));
  t.after(() => rmSync(directory, { recursive: true, force: true }));
  mkdirSync(join(directory, 'docs'));
  writeFileSync(join(directory, 'version.txt'), `${version}\n`);
  writeFileSync(join(directory, 'docs/@next.md'), read('docs/@next.md'));
  writeFileSync(join(directory, 'docs/readme.md'), read('.github/fixtures/release-docs-index.md'));
  writeFileSync(join(directory, 'docs/_coverpage.md'), '# Taffy <small>v4</small>\n\n[Download v4.0.0](https://github.com/atuttle/Taffy/archive/v4.0.0.zip)\n');
  const run = () => execFileSync(process.execPath, [resolve(root, '.github/scripts/snapshot-release-docs.cjs')], { cwd: directory });
  run();
  const snapshot = readFileSync(join(directory, `docs/${version}.md`), 'utf8');
  assert.equal(snapshot, read('docs/@next.md').replaceAll('@version@', version));
  assert.ok(snapshot.includes(`https://github.com/atuttle/Taffy/releases/tag/v${version}`));
  const index = readFileSync(join(directory, 'docs/readme.md'), 'utf8');
  for (const expected of [`**Taffy ${version}**`, `archive/v${version}.zip`, `Download v${version}`, `href="#/${version}"`, `> [Docs](${version}.md)`]) {
    assert.ok(index.includes(expected), expected);
  }
  assert.ok(index.includes('href="#/4.0.0"'), 'keep older docs available');
  const major = version.split('.')[0];
  assert.ok(index.includes(`### Taffy ${major}.x\n\n<ul class="version-grid">\n  <li class="current"><a href="#/${version}">v${version}</a></li>`));
  assert.equal(index.match(/class="current"/g).length, 1);
  if (major === '5') assert.ok(index.indexOf('### Taffy 5.x') < index.indexOf('### Taffy 4.x'));
  const cover = readFileSync(join(directory, 'docs/_coverpage.md'), 'utf8');
  assert.ok(cover.includes(`<small>v${major}</small>`));
  assert.ok(cover.includes(`[Download v${version}](https://github.com/atuttle/Taffy/archive/v${version}.zip)`));
  run();
  assert.equal(readFileSync(join(directory, 'docs/readme.md'), 'utf8'), index);
  assert.equal(readFileSync(join(directory, 'docs/_coverpage.md'), 'utf8'), cover);
  writeFileSync(join(directory, 'docs/@next.md'), `${read('docs/@next.md')}\nNew release documentation.\n`);
  run();
  assert.match(readFileSync(join(directory, `docs/${version}.md`), 'utf8'), /New release documentation/);
});
}

test('workflow holds an existing release PR in draft before updating and readies it after the docs push', async () => {
  const workflow = read('.github/workflows/release.yml');
  assert.ok(workflow.indexOf('Hold release PR in draft') < workflow.indexOf('uses: googleapis/release-please-action@'));
  assert.ok(workflow.indexOf('git push') < workflow.indexOf('Mark release PR ready'));
  const pr = { draft: false, node_id: 'release-pr' };
  const calls = [];
  const github = {
    rest: { pulls: {
      async list(options) {
        assert.equal(options.head, 'atuttle:release-please--branches--main');
        return { data: [pr] };
      },
      async get(options) {
        assert.equal(options.pull_number, 42);
        return { data: pr };
      },
    } },
    async graphql(query, { id }) {
      assert.equal(id, pr.node_id);
      pr.draft = query.includes('convertPullRequestToDraft');
      calls.push(pr.draft ? 'draft' : 'ready');
    },
  };
  const runStep = name => {
    const start = workflow.indexOf(`- name: ${name}`);
    const end = workflow.indexOf('\n      - ', start);
    const step = workflow.slice(start, end === -1 ? undefined : end);
    const source = step.split('script: |\n')[1];
    return runInNewContext(`(async () => {${source}\n})()`, {
      github, context: { repo: { owner: 'atuttle', repo: 'Taffy' } },
      process: { env: { RELEASE_PR: '42' } },
    });
  };
  await runStep('Hold release PR in draft');
  assert.equal(pr.draft, true);
  await runStep('Mark release PR ready');
  assert.equal(pr.draft, false);
  assert.deepEqual(calls, ['draft', 'ready']);
});

test('PR title check accepts release titles and rejects non-conventional titles', () => {
  const source = read('.github/workflows/require-conventional-title.yml').split('script: |\n')[1];
  for (const [title, valid] of [
    ['fix: handle headers', true], ['feat(api): add a hook', true], ['feat!: remove support', true],
    ['chore(main): release 4.1.0', true], ['Update headers', false], ['fix: ', false],
  ]) {
    let failure;
    runInNewContext(source, {
      context: { payload: { pull_request: { title } } },
      core: { setFailed: message => { failure = message; } },
    });
    assert.equal(!failure, valid, title);
  }
});
