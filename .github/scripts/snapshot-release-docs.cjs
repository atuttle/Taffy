const { readFileSync, writeFileSync } = require('node:fs');

const version = readFileSync('version.txt', 'utf8').trim();
if (!/^\d+\.\d+\.\d+$/.test(version)) {
  throw new Error(`Expected a stable release version, got: ${version}`);
}

const marker = '<!--new_docs_links_here-->';
let index = readFileSync('docs/readme.md', 'utf8');
if (!index.includes(marker)) {
  throw new Error('Missing documentation version-list marker');
}

writeFileSync(
  `docs/${version}.md`,
  readFileSync('docs/@next.md', 'utf8').replaceAll('@version@', version)
);

const major = version.split('.')[0];
const section = `### Taffy ${major}.x\n\n<ul class="version-grid">`;
const item = `  <li class="current"><a href="#/${version}">v${version}</a></li>`;
index = index.replaceAll(' class="current"', '');
const existingItem = `  <li><a href="#/${version}">v${version}</a></li>`;
if (index.includes(existingItem)) {
  index = index.replace(existingItem, item);
} else if (index.includes(section)) {
  index = index.replace(section, `${section}\n${item}`);
} else {
  index = index.replace(marker, `${marker}\n\n${section}\n${item}\n</ul>`);
}
index = index
  .replace(/\*\*Taffy \d+\.\d+\.\d+\*\* is the latest stable release\./, `**Taffy ${version}** is the latest stable release.`)
  .replace(/(https:\/\/github.com\/atuttle\/Taffy\/archive\/v)\d+\.\d+\.\d+/g, `$1${version}`)
  .replace(/Download v\d+\.\d+\.\d+/, `Download v${version}`)
  .replace(/(class="btn btn-secondary" href="#\/)\d+\.\d+\.\d+/, `$1${version}`)
  .replace(/(> \[Release notes\]\(https:\/\/github.com\/atuttle\/Taffy\/releases\/tag\/v)\d+\.\d+\.\d+/, `$1${version}`)
  .replace(/> \[Docs\]\(\d+\.\d+\.\d+\.md\)/, `> [Docs](${version}.md)`);
writeFileSync('docs/readme.md', index);

const cover = readFileSync('docs/_coverpage.md', 'utf8')
  .replace(/<small>v\d+<\/small>/, `<small>v${major}</small>`)
  .replace(/Download v\d+\.\d+\.\d+/, `Download v${version}`)
  .replace(/(https:\/\/github.com\/atuttle\/Taffy\/archive\/v)\d+\.\d+\.\d+/, `$1${version}`);
writeFileSync('docs/_coverpage.md', cover);
