#!/bin/bash
# External diff dispatcher for Sourcetree (right-click -> External Diff).
# Visual + markup only. Text-diff lives inline via git textconv.
#
# Modes (pdf only):
#   markup  - marked-up diff PDF, opens in Preview
#   visual  - diff-pdf interactive viewer (blocking — close to release Sourcetree)
#   both    - both (DEFAULT)

LOCAL="$1"
REMOTE="$2"
MODE="${3:-both}"

if [ -z "$LOCAL" ] || [ -z "$REMOTE" ]; then
  echo "Usage: $0 <old-file> <new-file> [markup|visual|both]"
  exit 1
fi

filename="${REMOTE##*/}"
ext="${filename##*.}"
ext_lower=$(echo "$ext" | tr '[:upper:]' '[:lower:]')

DIFF_PDF="/opt/homebrew/bin/diff-pdf"
[ ! -x "$DIFF_PDF" ] && DIFF_PDF="/usr/local/bin/diff-pdf"

case "$ext_lower" in
  pdf)
    case "$MODE" in
      markup|both)
        OUT="/tmp/pdfdiff-$(date +%s).pdf"
        "$DIFF_PDF" --mark-differences --dpi=300 --output-diff="$OUT" "$LOCAL" "$REMOTE" 2>/dev/null
        [ -f "$OUT" ] && open "$OUT"
        ;;
    esac
    case "$MODE" in
      visual|both)
        "$DIFF_PDF" --view "$LOCAL" "$REMOTE"
        ;;
    esac
    ;;

  docx)
    # Stage temp files into Word's sandbox-accessible Documents folder.
    # Word stays open with Compare Result; wrapper exits immediately.
    STAGE="$HOME/Library/Containers/com.microsoft.Word/Data/Documents/git-diff"
    mkdir -p "$STAGE"
    SUBDIR="$STAGE/$(date +%s)-$$"
    mkdir -p "$SUBDIR"
    BASE="$SUBDIR/base.docx"
    CHANGED="$SUBDIR/changed.docx"
    cp "$LOCAL" "$BASE"
    cp "$REMOTE" "$CHANGED"

    osascript <<EOF
tell application "Microsoft Word"
  activate
  open POSIX file "$BASE"
  delay 2
  compare active document path "$CHANGED"
end tell
EOF

    # Prune staging dirs older than 1 day
    find "$STAGE" -mindepth 1 -maxdepth 1 -type d -mtime +1 -exec rm -rf {} \; 2>/dev/null || true
    ;;

  *)
    opendiff "$LOCAL" "$REMOTE"
    ;;
esac