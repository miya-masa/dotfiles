---
name: writing-changelog
description: Use when creating, updating, or rewriting a CHANGELOG.md in Keep a Changelog 1.1.0 format (English, six fixed sections, Unreleased on top). Not for release notes, announcements, or commit dumps.
---

# Writing a Keep a Changelog 1.1.0 CHANGELOG.md

## Overview

Target spec: https://keepachangelog.com/en/1.1.0/. The format is strict about structure and loose about wording. If the file does not have all of the following, it does not comply:

1. File named `CHANGELOG.md` (uppercase), written in English.
2. Preamble referencing Keep a Changelog and SemVer.
3. `## [Unreleased]` at the top — always, even if empty.
4. Every released version: `## [X.Y.Z] - YYYY-MM-DD` (ISO 8601, reverse chronological).
5. Inside each version, **only** these six subsection headings, and only the ones that apply:
   `### Added`, `### Changed`, `### Deprecated`, `### Removed`, `### Fixed`, `### Security`.
6. Reference-style compare links at the bottom.

If any of these is missing or a custom section heading has been invented, the file is out of spec. Use only these six section headings.

## When to Use

- Creating a new `CHANGELOG.md`
- Rewriting an existing changelog into Keep a Changelog format (often from a bespoke format)
- Adding a release entry for a version being cut now
- Adding the next unreleased entry for a change that just landed

**Do not use for:** Release notes blogs, marketing announcements, auto-generated commit dumps, per-PR descriptions.

## The Six Section Types — Decision Rules

Exactly these headings, spelled exactly this way, with no synonyms and no additions:

| Heading | When to use |
|---------|-------------|
| `### Added` | New features, new APIs, new config fields, new files the consumer touches |
| `### Changed` | Changes in existing behavior — including breaking changes (mark with `**BREAKING:**` prefix, see below) |
| `### Deprecated` | Soon-to-be removed features still present |
| `### Removed` | Features now removed from the codebase |
| `### Fixed` | Bug fixes |
| `### Security` | Vulnerability disclosures and related fixes |

**Do not** create sections named `Breaking Changes`, `BREAKING CHANGES`, `Migration`, `Rollback`, `Why`, `Internal`, `Notes`, `Misc`, `Other`, `Maintenance`. Content that would go under one of these belongs where the table below says.

### Where rejected content goes instead

| Content type | Put it in… |
|---|---|
| Breaking change itself | `### Changed` (or `### Removed`) with `**BREAKING:**` prefix on the bullet |
| Migration instructions (> 2 lines) | Separate `MIGRATION.md` or README section; link to it from the `### Changed` bullet |
| Rollback hazards / operational caveats | Separate README section; link to it from the `### Changed` bullet |
| Rationale / "why we did this" | One subordinate sentence in the bullet, not a whole subsection |
| Refactors with no user-visible effect | **Omit.** Changelogs are for humans consuming the release, not for the codebase's commit log |

Example — condensing a custom `### Migration` section into a `### Changed` bullet:

```markdown
### Changed

- **BREAKING:** `NewConnector` no longer implicitly upserts the stream configuration.
  Services that depended on the old behavior must set `ManageStream: true`. See
  [MIGRATION.md](MIGRATION.md) or the "Stream ownership" section in the README.
```

## Required File Skeleton

Paste this as the starting point and fill it in:

```markdown
# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [X.Y.Z] - YYYY-MM-DD

### Added

- ...

### Changed

- ...

### Fixed

- ...

## [X.Y.W] - YYYY-MM-DD

### Added

- ...

[unreleased]: https://<repo>/compare/vX.Y.Z...HEAD
[X.Y.Z]: https://<repo>/compare/vX.Y.W...vX.Y.Z
[X.Y.W]: https://<repo>/releases/tag/vX.Y.W
```

Notes on the skeleton:

- Preamble lines are required; they tell readers which contract the file follows.
- `## [Unreleased]` is present even when empty. It is the single allowed place for "things landed on main but not yet tagged".
- Omit subsection headings that don't apply in a given release (don't leave empty `### Deprecated`).
- Reference-style link keys at the bottom use lowercase `[unreleased]` but version keys match the bracketed heading text (`[0.3.0]`). The rendered page works either way; match the heading for grep-ability.
- For the very first tagged release, link to the tag page, not a compare range.

## Rules That Override Your Intuition

Each rule pairs a common mistake with what the spec requires.

### 1. Unreleased is always present, even if empty

Wrong: omit it when there are no pending entries.
Right: keep `## [Unreleased]` with no subsections below it. When you add the next entry, it goes here first; when you cut a version, you rename this heading.

### 2. Every released version has a date

Wrong: historical versions with unknown dates get no date line.
Right: look up the git tag date (`git log -1 --format=%cs vX.Y.Z`) or, if the tag is missing, use the merge date of the release commit. If the date is truly unrecoverable and the version predates this file, document that explicitly with a short note *outside* any `###` subsection — but treat this as an exceptional case, not a license to skip dates going forward.

### 3. Reverse chronological, latest first

Wrong: append new versions at the bottom because the file grows over time.
Right: `Unreleased` → newest version → oldest version → compare links.

### 4. Group by change type, not by subsystem

Wrong:
```
### Connector
- Added ManageStream
### Publisher
- Fixed retry
```

Right:
```
### Added
- `ManageStream` field on `JetStreamConfig`

### Fixed
- Publisher retry race
```

### 5. One bullet, one change, written for humans

Bullet entries are user-facing prose. They do not reference PR numbers, commit SHAs, or ticket IDs unless a reader cares to follow them. They do not say "refactor internal foo" — if the consumer can't observe it, omit it.

### 6. Breaking changes go in `### Changed` (or `### Removed`) with a prefix

The spec has no "Breaking Changes" section and never will. Mark the bullet with `**BREAKING:**` at the front so grep finds it.

```markdown
### Changed

- **BREAKING:** Renamed `ConfigV2` to `Config`. Consumers must update imports.
```

If the breaking change is a removal, it goes in `### Removed` with the same prefix.

### 7. YANKED releases are in-line, not a new section

A release withdrawn after publish is annotated on its heading, not moved:

```markdown
## [1.2.3] - 2026-03-11 [YANKED]
```

The `[YANKED]` token is uppercase and bracketed so tooling can parse it. Do not delete the section; leave the entries so the historical record is intact.

## Quick Reference — What To Do When

| Situation | Action |
|-----------|--------|
| Landed a change on `main`, no tag yet | Add bullet under `## [Unreleased]` in the correct category |
| Cutting version X.Y.Z now | Rename `## [Unreleased]` → `## [X.Y.Z] - <today ISO>`, add a fresh empty `## [Unreleased]` above it, update/add compare links |
| Rewriting a non-standard changelog | Map existing bullets to the six categories, drop internal-only entries, add preamble + Unreleased + dates + compare links, put ops content (migration/rollback) elsewhere |
| Unknown historical date | `git log -1 --format=%cs vX.Y.Z`; if the tag is missing, fall back to the release merge commit |
| Breaking change | `### Changed` (or `### Removed`) bullet prefixed with `**BREAKING:**` |
| Retracted release | Append `[YANKED]` to the version heading; keep the entries |

## Common Mistakes

| Mistake | Fix |
|---------|-----|
| Invented sections: `Breaking Changes`, `Migration`, `Why`, `Internal` | Use the six allowed headings; route overflow content to README/MIGRATION |
| Omitted `## [Unreleased]` | Add it to the top, even empty |
| Missing date on historical version | Pull from `git log -1 --format=%cs <tag>`; if truly unknown, annotate exceptionally |
| Japanese or mixed-language prose | Keep a Changelog is English-first; translate the existing prose |
| Bullet is a commit message (`refactor: unify close pattern`) | Rewrite as user-visible statement, or drop if invisible to consumers |
| Ticket/PR IDs in every bullet | Only include when the reader would usefully follow them |
| Version headings at the bottom | Reverse chronological: newest directly after Unreleased |
| Subsection order varies across versions | Use the spec order: Added, Changed, Deprecated, Removed, Fixed, Security |
| Empty `### Fixed` kept under a version that had no fixes | Omit the heading |
| First-release compare link uses `compare/...vX.Y.Z` with no parent | Use `releases/tag/vX.Y.Z` (GitHub) or `-/tags/vX.Y.Z` (GitLab) |

## Verification Checklist

Before handing the file over, grep for all of these:

- [ ] `## [Unreleased]` exists exactly once, at the top
- [ ] Every released version matches `## \[\d+\.\d+\.\d+\] - \d{4}-\d{2}-\d{2}` (or ends with ` [YANKED]`)
- [ ] Every `###` subsection is one of Added/Changed/Deprecated/Removed/Fixed/Security
- [ ] Versions are in reverse chronological order
- [ ] Preamble references Keep a Changelog and SemVer
- [ ] Compare links exist for `[unreleased]` and every released version
- [ ] No Japanese characters remain (`LC_ALL=C grep -P '[^\x00-\x7F]' CHANGELOG.md` returns only intentional non-ASCII like en-dashes)
- [ ] No bullet is a raw commit message or refactor that the consumer can't observe
