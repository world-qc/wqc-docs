# Contributing to wqc-docs

Thank you for helping improve the World Quantum Computer documentation archive. This repository is the source of truth for protocol docs, whitepapers, examples, and related materials.

## Code of Conduct

This project follows the [Contributor Covenant Code of Conduct](CODE_OF_CONDUCT.md). By participating, you agree to uphold it. Report unacceptable behavior using the contact details in that document.

## What We Welcome

Most contributions fall into one of these categories:

| Kind | Examples | Typical review bar |
|------|----------|--------------------|
| **Typos & clarity** | Spelling, grammar, broken links, formatting | Fast path if the meaning is unchanged |
| **Translations** | Proposed wording in another language that matches English | Must track a specific English revision; discuss placement with maintainers |
| **New specs & guides** | Markdown under `/spec`, `/examples`, worker guides | Needs a clear purpose and maintainer review |
| **Figures & assets** | Diagrams, screenshots, SVG/PNG for specs | Prefer source-editable formats when possible |
| **Substantive protocol changes** | Whitepaper / yellowpaper / tokenomics meaning | **Not** merged casually — see below |

If you are unsure which category applies, open an issue first and describe the intent.

## Document tiers (read this before editing)

Not every Markdown file has the same weight. Maintainers treat documents differently depending on how much they define the protocol. **Path does not decide the tier.** The current inventory is the [Document Map in README.md](README.md#document-map); this file only states how to classify a document and how to review it.

### How to classify

1. If the document has a front-matter line `- **Tier:** A`, `B`, or `C`, that field is authoritative.
2. Otherwise apply these directory defaults:
   - **A** — versioned whitepapers under `/whitepaper/`, and `/tokenomics/` or `/manifesto/` when present
   - **B** — `/examples/`
   - **C** — this file, `README.md`, `CODE_OF_CONDUCT.md`, license text
3. Files under `/spec/` have **no** directory default. They must declare `Tier:` in front matter. A spec PR that omits it is incomplete.
4. If still unclear, treat the change as **Tier A** and open an issue before rewriting meaning.

### Tier A — Canonical protocol documents (protected)

These define the public protocol narrative (whitepapers, yellowpaper-like specs, target architecture, tokenomics). They must not be rewritten casually.

**Rules for Tier A:**

1. **Do not open a PR that silently rewrites meaning.** Typos, broken links, and formatting-only fixes are fine. Changes to claims, formulas, security assumptions, economics, or roadmap status are **substantive**.
2. **Substantive changes require an issue first.** Open a GitHub Issue that states:
   - which document and section you want to change
   - why the current text is wrong or incomplete
   - the proposed replacement (or a clear outline)
   - whether implementations (`wqc-core`, `wqc-node`, `wqc-orchestrator`, …) already match the proposal
3. **One concern per PR.** Do not mix typo cleanup with protocol redesign.
4. **Versioned whitepapers are historical.** Prefer adding a **new versioned file** or an errata / scope note over rewriting an already published version in place. In-place edits to published versions are limited to errata-style corrections that maintainers explicitly approve.
5. **Maintainers may close or request redesign** of PRs that change Tier A meaning without prior discussion. This is intentional: these docs are cited by the community and must stay reviewable.

Until mainnet, maintainers may make substantive Tier A changes in a pull request without a prior issue. The pull request states what changes and why, and whether implementations match. Contributors outside the maintainers still open an issue first.

### Tier B — Working specs and examples

Implementation snapshots, examples, and operational notes that track the codebase. These may evolve with the code. Still keep PRs focused, and call out any behavior change that workers or clients must follow.

### Tier C — Meta docs

Contributor-facing repo meta. Improvements are welcome; keep tone consistent with the rest of the archive.

### Not tiered — generated content (`/openapi`, `/site`)

`/openapi` holds HTTP API descriptions copied from the repositories that serve them, and `/site` holds the sources for the rendered reference published to GitHub Pages.

**Do not hand-edit files under `/openapi`.** They are overwritten by the sync workflow, so a manual fix disappears on the next merge upstream and, until then, makes the published contract disagree with the running service. Fix the description in the implementation repository instead; a pull request opens here automatically. See [`openapi/README.md`](openapi/README.md).

Changes to `/site` (layout, styling, the ReDoc template) are ordinary contributions and are reviewed like Tier C.

## Typos and small clarity fixes

1. Fork and branch from `main`.
2. Keep the change minimal — fix the typo or unclear sentence without restating nearby sections.
3. In the PR description, say that the change is **meaning-preserving**.
4. If a “typo fix” actually changes a formula, constant, or claim, treat it as Tier A substantive and open an issue first.

## Translation proposals

English in this repository is authoritative for protocol wording.

1. Open an issue before submitting a large translation so maintainers can agree on language, scope, and where the text should live.
2. In the PR, **cite the English source path and revision** (commit SHA or release tag) you translated from.
3. Do not invent new protocol claims in a translation. If English is ambiguous or wrong, fix or discuss English here first, then translate.
4. Keep filenames and section structure aligned with English where practical so reviewers can diff section-by-section.

## Adding new specifications (Markdown)

1. Open an issue describing the audience (client, worker, implementer) and what gap the doc fills.
2. Place the file under the right top-level directory (`/spec`, `/examples`, …). Avoid putting new canonical protocol narrative under `/whitepaper/` unless maintainers agree it belongs there.
3. Use clear Markdown:
   - One H1 title
   - Stable section headings
   - Front matter including **Status** and, for `/spec/` files, **Tier** (`A` or `B`)
4. Link related implementation docs (e.g. `wqc-core` README, `trace-spec`) when the spec depends on them.
5. If the spec changes wire formats or APIs, note compatibility impact in the PR.
6. Add the file to the [README Document Map](README.md#document-map).

### Suggested front matter for new specs

```markdown
# Title

- **Status:** Draft
- **Tier:** B
- **Audience:** Worker implementers
- **Related:** wqc-node P2P protocols, wqc-core `/compute`
```

## Adding images and diagrams

1. Store assets next to the document that uses them, or under a clear `assets/` / `images/` folder for that topic.
2. Prefer SVG or other editable sources for diagrams; PNG/WebP for screenshots.
3. Use relative Markdown links, e.g. `![Architecture](./images/architecture.svg)`.
4. Keep files reasonably sized; do not commit huge binaries or generated build artifacts.
5. In the PR, briefly explain what the figure shows and which section references it.
6. Do not embed confidential keys, private endpoints, or personal data in screenshots.

## Pull request process

1. Fork the repository and create a branch from `main`.
2. Make a focused change set.
3. Open a PR against `main` with:
   - a short title
   - category (typo / translation / new spec / Tier A substantive)
   - link to the related issue (required for Tier A substantive changes)
4. Respond to review comments; maintainers may ask for splits if a PR mixes tiers.

### Branch naming

Examples:

- `fix/typo-whitepaper-0.3`
- `docs/spec-bootstrap-api`
- `feat/examples-phase-c-noise`
- `translate/fr-readme-outline`

## What will not be merged as-is

- Large unsolicited rewrites of Tier A documents
- “Drive-by” whitepaper edits that change economics, security claims, or roadmap without an issue
- Translations that diverge from English meaning
- Generated or scraped content without clear authorship and review
- Hand edits to `/openapi` — change the description in the implementation repository
- Secrets, private keys, or non-public infrastructure details

## Licensing

By contributing, you agree that your contributions are licensed under the same terms as this repository: the [GNU Free Documentation License v1.3](LICENSE) (GFDL-1.3).

## Questions

Open a [GitHub Issue](https://github.com/world-qc/wqc-docs/issues) if you are unsure whether a change is Tier A, or if you need guidance on where a new document should live. We would rather discuss early than reject a large rewrite later.
