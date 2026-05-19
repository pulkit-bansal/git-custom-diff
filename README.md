# git-doc-diff-mac

Git-native diff for `.pdf` and `.docx` files on macOS. Treats Office documents the way developers treat code — inline text diffs in your git GUI's standard diff pane, plus on-demand visual diffs via right-click → External Diff.

## What you get

| Format | Inline diff (git/Sourcetree diff pane) | External visual diff (right-click) |
|---|---|---|
| `.pdf` | Text extracted via `qpdf` + `pdftotext` | `diff-pdf` marked-up PDF in Preview + interactive viewer |
| `.docx` | Text extracted via `pandoc` (→ markdown) | Microsoft Word Compare via AppleScript (tracked changes) |

Not covered: `.xlsx`, `.pptx`. See [Why these choices](#why-these-choices).

## Prerequisites

- macOS (tested on 14+)
- [Homebrew](https://brew.sh)
- Git
- A git GUI with configurable external-diff hook (e.g., Sourcetree)
- Microsoft Word for Mac (only needed for `.docx` external diff)

## Install

### Option A — one-shot

```bash
git clone <this-repo-url> ~/git-doc-diff-mac
cd ~/git-doc-diff-mac
./install.sh
```

### Option B — manual

1. Install CLI tools:
   ```bash
   brew install diff-pdf qpdf poppler pandoc
   ```
2. Copy scripts to `~/bin/`:
   ```bash
   mkdir -p ~/bin
   cp bin/*.sh ~/bin/
   chmod +x ~/bin/*.sh
   ```
3. Register textconv drivers globally:
   ```bash
   git config --global diff.pdf.textconv ~/bin/pdf-to-text.sh
   git config --global diff.pdf.cachetextconv true
   git config --global diff.docx.textconv ~/bin/docx-to-text.sh
   git config --global diff.docx.cachetextconv true
   ```
4. Activate drivers via global gitattributes:
   ```bash
   touch ~/.gitattributes_global
   git config --global core.attributesfile ~/.gitattributes_global
   cat >> ~/.gitattributes_global <<'ATTR'
   *.pdf diff=pdf
   *.docx diff=docx
   ATTR
   ```
5. Wire Sourcetree's External Diff tool:
   - Sourcetree → Settings → Diff → External Diff Tool → **Custom**
   - Diff Command: `/Users/<you>/bin/pdfdiff-dispatcher.sh`
   - Arguments: `$LOCAL $REMOTE`
6. On first `.docx` external diff, macOS will prompt to allow Sourcetree to control Microsoft Word — click Allow. The sandbox grant persists.

## How it works

### Inline diff (textconv layer)

Git's [textconv](https://git-scm.com/docs/gitattributes#_performing_text_diffs_of_binary_files) mechanism runs a script on each version of a binary file, then diffs the script's text output. Activated per-extension via `~/.gitattributes_global`. Cached (`cachetextconv true`) so identical blobs aren't re-converted.

- **PDF pipeline**: `qpdf --flatten-annotations=all` → `pdftotext -layout`. Flattening means sticky notes, highlights and other annotations appear in the extracted text.
- **DOCX pipeline**: `pandoc --from=docx --to=markdown --wrap=none`. Markdown diffs cleaner than raw HTML or plain text.

### External visual diff (dispatcher layer)

Sourcetree's "External Diff" calls `pdfdiff-dispatcher.sh "$LOCAL" "$REMOTE"`. The dispatcher branches on file extension:

- **`.pdf`**: runs `diff-pdf --mark-differences` to produce a marked-up PDF (opens in Preview) and `diff-pdf --view` for the interactive side-by-side viewer (blocking — close window to release Sourcetree).
- **`.docx`**: copies both files into `~/Library/Containers/com.microsoft.Word/Data/Documents/git-diff/` (Word's sandbox-accessible area — bypasses macOS file-permission prompts), then runs AppleScript: `open base.docx; compare active document path "changed.docx"`. Word opens with a "Compare Result" document showing tracked changes. Wrapper exits immediately so Sourcetree releases the temp files; Word stays open for review.

### Why these choices

- **No `.xlsx`** — Microsoft's Spreadsheet Compare is Windows-only (uses COM/ActiveX, doesn't exist on macOS). Excel for Mac has no native Compare feature and no AppleScript verb for it. Third-party tools work (Beyond Compare, DiffEngineX) but aren't shipped here.
- **No `.pptx`** — PowerPoint for Mac has Compare in the UI but doesn't expose it via AppleScript. GUI scripting via System Events is fragile and breaks on each PowerPoint update. Not worth shipping.
- **Word documents opened read-write, not read-only** — Word's Compare command refuses read-only documents (confirmed via testing). Older reference implementations like [davenquinn/compare-documents](https://github.com/davenquinn/compare-documents) used `with read only` and no longer work on modern Word builds.
- **DOCX files staged into Word's sandbox container** — Word 2016+ runs sandboxed; AppleScript Compare on arbitrary paths triggers a macOS file-access prompt for each file. Staging into `~/Library/Containers/com.microsoft.Word/Data/Documents/` bypasses this — Word has automatic access to its own container.

## Verify

```bash
# Inline textconv drivers
~/bin/pdf-to-text.sh some.pdf       # prints extracted text
~/bin/docx-to-text.sh some.docx     # prints markdown

# External diff dispatcher
~/bin/pdfdiff-dispatcher.sh a.pdf  b.pdf      # opens Preview + diff-pdf viewer
~/bin/pdfdiff-dispatcher.sh a.docx b.docx     # opens Word Compare

# Inline diff in git CLI (run inside a repo with a modified tracked .docx/.pdf)
git diff -- changed.docx
```

In Sourcetree: modify a tracked `.docx` or `.pdf`, look at the staged diff. Text should appear inline in the diff pane. Right-click the file → External Diff → visual review.

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| `git diff` shows nothing for a changed binary file | gitattributes rule missing | `grep <ext> ~/.gitattributes_global` — should match `*.<ext> diff=<ext>` |
| Sourcetree shows "binary files differ" | gitattributes rule missing, or Sourcetree cached state | Add rule, restart Sourcetree |
| Inline diff works in `git diff` but not Sourcetree | Sourcetree using its own diff config | Set Sourcetree to "Use system Git" |
| Word Compare opens but only one file appears | `with read only` flag on the AppleScript `open` | Don't customize the dispatcher — shipped version doesn't use it |
| macOS sandbox prompt for every docx diff | Staging path wrong, or Word container missing | Confirm `~/Library/Containers/com.microsoft.Word/Data/Documents/` exists |
| AppleScript error -1708 "doesn't understand compare" | Document state issue or Word build bug | Increase `delay` after `open` (default 2s); check Word version via `Help → Check for Updates` |
| Word built-in Compare GUI itself broken | Known Word for Mac regression (e.g., v16.109, May 2026) | Update Word; if still broken, file feedback via `Help → Feedback → Report a problem` |

## Limitations

- macOS only. AppleScript path is Mac-specific. Windows equivalents exist ([ForNeVeR/ExtDiff](https://github.com/ForNeVeR/ExtDiff)) but aren't covered here.
- DOCX external diff requires Microsoft Word for Mac. LibreOffice's compare is different and isn't wired up.
- AppleScript Compare relies on Word for Mac's `compare` verb continuing to exist. Microsoft regressed it briefly in 2016 and the May 2026 16.109 build; current builds work.
- Doesn't cover `.xlsx`, `.pptx`, `.gdoc`. See [Why these choices](#why-these-choices).

## File map

```
bin/
  pdf-to-text.sh             textconv driver for PDFs
  docx-to-text.sh            textconv driver for DOCX
  pdfdiff-dispatcher.sh      external diff dispatcher (PDF + DOCX)
config/
  gitattributes-global       template attributes file
install.sh                   one-shot installer
README.md                    this file
```
