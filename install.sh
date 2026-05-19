#!/usr/bin/env bash
# One-shot installer for git-doc-diff-mac.
# Idempotent — safe to re-run.

set -euo pipefail

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
BIN_DIR="$HOME/bin"
ATTR_FILE="$HOME/.gitattributes_global"

echo "==> Installing CLI tools via Homebrew"
if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew not found. Install from https://brew.sh first." >&2
  exit 1
fi
brew install diff-pdf qpdf poppler pandoc

echo "==> Copying scripts to $BIN_DIR"
mkdir -p "$BIN_DIR"
cp "$REPO_DIR/bin/pdf-to-text.sh"        "$BIN_DIR/"
cp "$REPO_DIR/bin/docx-to-text.sh"       "$BIN_DIR/"
cp "$REPO_DIR/bin/pdfdiff-dispatcher.sh" "$BIN_DIR/"
chmod +x "$BIN_DIR"/pdf-to-text.sh "$BIN_DIR"/docx-to-text.sh "$BIN_DIR"/pdfdiff-dispatcher.sh

echo "==> Registering git textconv drivers"
git config --global diff.pdf.textconv  "$BIN_DIR/pdf-to-text.sh"
git config --global diff.pdf.cachetextconv true
git config --global diff.docx.textconv "$BIN_DIR/docx-to-text.sh"
git config --global diff.docx.cachetextconv true

echo "==> Setting global gitattributes file"
touch "$ATTR_FILE"
git config --global core.attributesfile "$ATTR_FILE"

echo "==> Ensuring attribute rules are present"
grep -qE '^\*\.pdf\s+diff=pdf'   "$ATTR_FILE" || echo "*.pdf  diff=pdf"  >> "$ATTR_FILE"
grep -qE '^\*\.docx\s+diff=docx' "$ATTR_FILE" || echo "*.docx diff=docx" >> "$ATTR_FILE"

echo
echo "==> Done. Manual step: wire Sourcetree."
echo "    Settings -> Diff -> External Diff Tool -> Custom"
echo "    Diff Command: $BIN_DIR/pdfdiff-dispatcher.sh"
echo "    Arguments:    \$LOCAL \$REMOTE"
echo
echo "==> Smoke test:"
echo "    $BIN_DIR/pdf-to-text.sh  /path/to/some.pdf"
echo "    $BIN_DIR/docx-to-text.sh /path/to/some.docx"
echo "    $BIN_DIR/pdfdiff-dispatcher.sh a.docx b.docx"
