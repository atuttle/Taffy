# Changelog

## [5.0.0](https://github.com/atuttle/Taffy/compare/v4.1.0...v5.0.0) (2026-12-02)


### ⚠ BREAKING CHANGES

* **dashboard:** The dashboard and generated docs now default to grouped mode when no browser view is saved. Set defaultResourceView to name to retain the Taffy 4.x initial view.
* **cors:** allowCrossDomain=false now disables automatic resource CORS headers and OPTIONS responses. Enable true or an allowed-host list, or provide application OPTIONS and headers, if relying on the previous behavior.
* default API responses to noindex ([#475](https://github.com/atuttle/Taffy/issues/475))

### Features

* **dashboard:** default to collapsed resource groups ([#482](https://github.com/atuttle/Taffy/issues/482)) ([434ed77](https://github.com/atuttle/Taffy/commit/434ed77463ba9299fa85bec513e545599abb97a9))
* default API responses to noindex ([#475](https://github.com/atuttle/Taffy/issues/475)) ([ec35d83](https://github.com/atuttle/Taffy/commit/ec35d83a041c222fba02a53cf598fccb85a289bf))
* expose taffy: metadata, including your own keys, to resources and hooks ([#490](https://github.com/atuttle/Taffy/issues/490)) ([ff7d680](https://github.com/atuttle/Taffy/commit/ff7d68054783a01db99a2e821e00e8ff2ba524e2))
* show which resources make cold starts slow ([#488](https://github.com/atuttle/Taffy/issues/488)) ([c5fd925](https://github.com/atuttle/Taffy/commit/c5fd9255553754a0c0fbb437543c094c6efe9401))


### Bug Fixes

* **ci:** handle releases without a new pull request ([#483](https://github.com/atuttle/Taffy/issues/483)) ([d5dad6a](https://github.com/atuttle/Taffy/commit/d5dad6af8f29a7eb7ae854eae7e0b9b2e8ef9205))
* **cors:** respect disabled automatic CORS ([#476](https://github.com/atuttle/Taffy/issues/476)) ([99ccf4a](https://github.com/atuttle/Taffy/commit/99ccf4a391a551bae4f2a8ec1e988e4f3b315b6a))
* **dashboard:** label URI token arguments as required in docs ([#486](https://github.com/atuttle/Taffy/issues/486)) ([0444d84](https://github.com/atuttle/Taffy/commit/0444d84aeff21713c6ade23a76023ba90e2dcbad))
* **docs:** open the right panel for route aliases ([#491](https://github.com/atuttle/Taffy/issues/491)) ([a40d177](https://github.com/atuttle/Taffy/commit/a40d177f45de4589ff648bbd2a4ecfaecca52a0b))
* pass empty URI tokens instead of throwing or shifting later tokens ([#487](https://github.com/atuttle/Taffy/issues/487)) ([f93e542](https://github.com/atuttle/Taffy/commit/f93e5426bc80d201186a815b02ad88bbad6d6e88))

## [4.1.0](https://github.com/atuttle/Taffy/compare/v4.0.1...v4.1.0) (2026-12-01)


### Features

* group resources in dashboard, docs, and OpenAPI ([#360](https://github.com/atuttle/Taffy/issues/360)) ([202662b](https://github.com/atuttle/Taffy/commit/202662b9d1b35595fae2840f47d42cf5b82972ce))
* return 400 naming missing required fields instead of a 500 ([#481](https://github.com/atuttle/Taffy/issues/481)) ([58b50b7](https://github.com/atuttle/Taffy/commit/58b50b7dc58baa679d2decbb858ad027cc92e46a))


### Bug Fixes

* **dashboard:** omit optional arguments without defaults ([#477](https://github.com/atuttle/Taffy/issues/477)) ([8bf8594](https://github.com/atuttle/Taffy/commit/8bf859412ea51fda9d9cdf5bdbdc16dcd28e3b66))
* discover DI/1 resources when omitDirectoryAliases is on ([#479](https://github.com/atuttle/Taffy/issues/479)) ([b8beb4a](https://github.com/atuttle/Taffy/commit/b8beb4ad9ba6dd26d9cb863739b2e89512049163))
* stop dropping multipart PUT fields and uploads on Adobe ColdFusion ([#480](https://github.com/atuttle/Taffy/issues/480)) ([d56ce40](https://github.com/atuttle/Taffy/commit/d56ce40b75ee3ba19d8f5b9f540a20a8d8a1b59e))

## [4.0.1](https://github.com/atuttle/Taffy/compare/v4.0.0...v4.0.1) (2026-12-01)


### Bug Fixes

* prevent startup failures with a null external factory ([#464](https://github.com/atuttle/Taffy/issues/464)) ([e0c5426](https://github.com/atuttle/Taffy/commit/e0c5426ac15dc91a473eb4b1904b13eae4a69caa)), closes [#463](https://github.com/atuttle/Taffy/issues/463)
* support ACF 2025 and expand test coverage ([18fbbb8](https://github.com/atuttle/Taffy/commit/18fbbb8380fbc4f16b6b89770eb71422c628d46b))
* support ACF 2025 and test current ACF releases ([a4da95a](https://github.com/atuttle/Taffy/commit/a4da95ad5e379fa4c224892af29e09059312c3ca))

## Changelog

Release Please records changes after v4.0.0 here. Earlier release notes are
available in [GitHub Releases](https://github.com/atuttle/Taffy/releases).
