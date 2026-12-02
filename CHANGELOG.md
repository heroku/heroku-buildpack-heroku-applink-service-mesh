# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- When the build platform sets `HEROKU_APPLINK_SERVICE_MESH_ALWAYS_PROXY=true`, the buildpack starts the Procfile `web` process behind `heroku-applink-service-mesh --always-proxy`, ignores `HEROKU_APPLINK_SERVICE_MESH_RELEASE_VERSION` and `HEROKU_APPLINK_SERVICE_MESH_S3_BUCKET`, and fails the build if the Procfile has no `web` process.

## [1.1.1] - 2026-03-31

### Fixed

- Fixed buildpack.toml compatibility with the classic buildpack-registry TOML parser by converting inline table syntax to expanded table syntax. ([#30](https://github.com/heroku/heroku-buildpack-heroku-applink-service-mesh/pull/30))

### Note

- v1.1.0 git tag exists but was never successfully published to the **classic buildpack registry** due to TOML parsing incompatibility (the buildpack-registry uses TOML gem 0.3.0 which only supports TOML spec 0.4.0, not the TOML 1.0.0 inline table syntax). The CNB release process was not affected. This release supersedes v1.1.0 for classic buildpack users.

## [1.1.0] - 2026-02-26 (Classic Registry: Not Published)

### Changed

- Changed the S3 URLs used for downloads to use AWS' dual-stack (IPv6 compatible) endpoint. ([#28](https://github.com/heroku/heroku-buildpack-heroku-applink-service-mesh/pull/28))

## [1.0.2] - 2026-01-30

### Added

- Add `bin/build` script and `buildpack.toml` files for CNB compatibility. ([#10](https://github.com/heroku/heroku-buildpack-heroku-applink-service-mesh/pull/10))

## [1.0.1] - 2025-07-07

### Added

- Add shellcheck to CI. ([#12](https://github.com/heroku/heroku-buildpack-heroku-applink-service-mesh/pull/12))

### Fixed

- Fix binary link to use /app as the source instead of the temporary build dir. ([#15](https://github.com/heroku/heroku-buildpack-heroku-applink-service-mesh/pull/15))

## [1.0.0] - 2025-06-24

### Added

- Initial release.

[unreleased]: https://github.com/heroku/heroku-buildpack-heroku-applink-service-mesh/compare/v1.1.1...HEAD
[1.1.1]: https://github.com/heroku/heroku-buildpack-heroku-applink-service-mesh/compare/v1.1.0...v1.1.1
[1.1.0]: https://github.com/heroku/heroku-buildpack-heroku-applink-service-mesh/compare/v1.0.2...v1.1.0
[1.0.2]: https://github.com/heroku/heroku-buildpack-heroku-applink-service-mesh/compare/v1.0.1...v1.0.2
[1.0.1]: https://github.com/heroku/heroku-buildpack-heroku-applink-service-mesh/compare/v1.0.0...v1.0.1
[1.0.0]: https://github.com/heroku/heroku-buildpack-heroku-applink-service-mesh/releases/tag/v1.0.0
