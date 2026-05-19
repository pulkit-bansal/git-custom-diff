#!/bin/bash
# Git textconv driver: PDF -> plain text on stdout.
# Pipeline: qpdf flatten annotations -> pdftotext -layout -> stdout.
# Used by Sourcetree's standard diff view via .gitattributes + git config.

INPUT="$1"
[ -z "$INPUT" ] && exit 1

QPDF="/opt/homebrew/bin/qpdf"
[ ! -x "$QPDF" ] && QPDF="/usr/local/bin/qpdf"

PDFTOTEXT="/opt/homebrew/bin/pdftotext"
[ ! -x "$PDFTOTEXT" ] && PDFTOTEXT="/usr/local/bin/pdftotext"

TMP="/tmp/pdf-to-text-$$-$(date +%s%N).pdf"
trap 'rm -f "$TMP"' EXIT

if [ -x "$QPDF" ]; then
  "$QPDF" --flatten-annotations=all "$INPUT" "$TMP" 2>/dev/null || cp "$INPUT" "$TMP"
else
  cp "$INPUT" "$TMP"
fi

"$PDFTOTEXT" -layout "$TMP" -
