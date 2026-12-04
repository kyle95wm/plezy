# About this fork

`kyle95wm/plezy` is a fork of [edde746/plezy](https://github.com/edde746/plezy).
Its `main` is upstream's `main` plus the fork's own commits, kept together by
merging upstream in, never by resetting to it.

## Keeping up with upstream

```bash
scripts/sync-upstream.sh
```

The script adds an `upstream` remote if needed, merges `upstream/main` into
`main`, and asks before pushing. If upstream changed the same lines as the fork,
it stops so you can resolve the conflict. Git remembers each resolution
(`rerere`), so the same conflict resolves itself next time.

Don't use GitHub's **Sync fork → Discard commits** button or
`git reset --hard upstream/main`: both drop every fork-only commit. **Sync fork →
Update branch** is fine, because it merges.

## Adding your own features

Branch from the fork's `main`, open the pull request against `kyle95wm/plezy`,
and merge it there. To keep a long-running branch current, merge `main` into it
after a sync.

To offer a feature to upstream too, branch from `upstream/main` instead, so the
pull request doesn't carry the fork's changes.

## What the fork changes

When a sync conflicts, keep upstream's change and reapply these on top:

- **Repo links point at `kyle95wm/plezy`:** download links, the in-app update
  feed (`lib/services/update_service.dart`), the macOS and Windows update feed
  in `.github/workflows/build.yml`, release tooling (`scripts/release/`),
  Linux and Windows packaging, and the website.
- **Left pointing at upstream on purpose:** `github.repository == 'edde746/plezy'`
  CI gates, app identifiers such as `com.edde746.plezy`, dependency forks,
  issue references in code comments, and the release-notes link.
- **Homebrew and WinGet** install upstream's build. The fork has no cask, and the
  README says so.
- **Android-only pull request checks:** the fork ships only the Android TV
  app, so `.github/workflows/ci.yml` runs the Linux, Apple and Windows native
  reliability jobs on upstream alone (`if: github.repository == 'edde746/plezy'`),
  and the `main` ruleset doesn't require them. Keep those gates when upstream
  changes the jobs. To build a release, run `build.yml` with only Android
  ticked; it publishes a GitHub release only when every platform is built.
- **Fork-only files:** this file and `scripts/sync-upstream.sh`.
