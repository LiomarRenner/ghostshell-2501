# ghostshell: documentation

Documentation of the setup: what the reference machine has installed and configured, at which version.

## Documents

| File | Role | Question it answers |
|---|---|---|
| [`inventory.md`](inventory.md) | State specification | What is installed and configured, at which version? |

## Documentation standard

**Format**
- **CommonMark** Markdown with the **GitHub (GFM)** extensions: tables, task lists, internal links between files and sections.
- UTF-8 encoding, LF line endings, one `#` heading per file.
- Every document opens with a **metadata table**: type, last update date (ISO 8601, `YYYY-MM-DD`), rule or format, related documents.

**Writing**
- Short, direct sentences. Tables for content of the same context. One short line per item in the inventory.
- No personal data: no names, accounts, hostnames or real network addresses. Examples use documentation ranges (`192.0.2.0/24`, `2001:db8::/32`, `example.com`; RFC 5737, 3849, 2606).
- Cross-references always by link (to the section), never "see above".

**Inventory rules**
- Only what was verified on the reference machine, with the real version (`pacman -Q`, `--version`). No justifications.
- It is the **specification** that `bootstrap.sh` will reproduce, so every install or configuration change updates it in the same commit.
