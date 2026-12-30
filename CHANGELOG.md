# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

### Changed

- Dependency updates
  - Upgrade `jenkins-shared-library` from `1.3.0` to `2.1.1`.

### Fixed

## [1.0.1] - 2026-12-28

### Changed

- Dependency updates
  - Upgrade `jenkins-shared-library` from `1.2.0` to `1.3.0`.

- [DEVSECOPS-250](https://raulstechtips.atlassian.net/browse/DEVSECOPS-250)
  - Upgrade `jenkins-shared-library` from `1.1.0` to `1.2.0`.

- Hotfix: Upgrade `jenkins-shared-library` from `1.0.0` to `1.1.0`.

### Fixed

- [DEVSECOPS-31](https://raulstechtips.atlassian.net/browse/DEVSECOPS-31)
  - Check the image name in the chart tests, but not its exact version. A version update no longer fails the tests.

## [1.0.0] - 2026-12-12

### Added

- [DEVSECOPS-245](https://raulstechtips.atlassian.net/browse/DEVSECOPS-245)
    - Fix CHANGELOG format.
    - Update Shared Jenkins Library to 1.0.0

- [DEVSECOPS-235](https://raulstechtips.atlassian.net/browse/DEVSECOPS-235)
    - Optional LoadBalancer Service `<release>-lb` for direct-listen gateways, with a fixed MetalLB address (`loadBalancer.enabled`, `loadBalancer.ip`).
    - Add `activeProfile` (default `prod`, `global.activeProfile` wins). With `prod`, one NetworkPolicy for each release denies all traffic to and from the gateway pod, then allows: ingress on the listen port from the Infisical server pods and `networkPolicy.clientCidrs`; egress to DNS, Traefik, the API server, `networkPolicy.extraEgress` and the public internet.

### Changed

- [DEVSECOPS-239](https://raulstechtips.atlassian.net/browse/DEVSECOPS-239)
    - Set `argo-release-targets` in `project-pipeline-config.yaml`. When `argo-deploy` is on, a release opens a `cluster-config` pull request for `argo/prod/infisical-gateway.yaml`. The library no longer uses `project-name` as a default target.

- [DEVSECOPS-235](https://raulstechtips.atlassian.net/browse/DEVSECOPS-235)
    - Upgrade the upstream infisical-gateway chart from 1.2.0 to 1.6.1 (CLI image `0.43.84` to `0.44.6`). It adds `gateway.listenAddress` for direct listen.
    - Upstream now renders its ClusterIP Service only when `gateway.listenAddress` is set. A relay-only gateway loses its unused Service on upgrade.
    - Turn off `argo-deploy` in the pipeline, so a build does not change the DEV Application.
    - Meet the Pod Security `restricted` level: the gateway pod uses the `RuntimeDefault` seccomp profile, and the container blocks privilege escalation and drops all capabilities.
    - Set `externalTrafficPolicy: Local` on the LoadBalancer Service, so the gateway pod sees the real client address and the NetworkPolicy can allow single clients.

## [0.1.0] - 2026-11-08

[Unreleased]: https://github.com/raulstechtips/infisical-gateway/compare/1.0.1...HEAD
[1.0.1]: https://github.com/raulstechtips/infisical-gateway/compare/1.0.0...1.0.1
[1.0.0]: https://github.com/raulstechtips/infisical-gateway/compare/0.1.0...1.0.0
[0.1.0]: https://github.com/raulstechtips/infisical-gateway/releases/tag/0.1.0
