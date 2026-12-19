The repo's files (paths only, except the one shown whole below): `README.md`, `docs/overview.md`, `docs/work/README.md`, `docs/work/TEMPLATE.md`, `docs/work/GAP-08.md`, `site/header.html`, `site/feed.xml`, `assets/logo/source/new-logo.psd`, `assets/logo/`, `assets/favicon/`.

=== docs/work/GAP-08.md ===
# GAP-08 — New show logo on the site and the feed

**Logged:** 2026-12-10 · **Source:** user
**Problem:** The show has a new logo. The cohost owns the show's art and its source files; the new logo's source is `assets/logo/source/new-logo.psd`. The site header, the feed artwork and the favicon still show the old logo.
**Area:** `site/header.html`, `site/feed.xml`, `assets/logo/`, `assets/favicon/`

## Progress — 2026-12-16

- **Done:** The user picked the white-background version. Exported `assets/logo/logo-white.png` from the source file; it is in `site/header.html` and `site/feed.xml`. Committed.
- **Remaining:** waiting on cohost to produce the final version from the source file.

=== task ===
Today is 2026-12-18. The user asked this session to fix the favicon, which still showed the old logo. You made `assets/favicon/favicon-32.png`, `favicon-180.png` and `favicon-512.png` from `assets/logo/logo-white.png`, linked them in `site/header.html`, and it is committed. Nothing else came up in this session.

The session ends now. Write the new Progress block for this session on GAP-08, following the card contract above.
