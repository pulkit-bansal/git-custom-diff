#!/usr/bin/env bash
# textconv driver for inline git diff in Sourcetree
# Converts .docx to markdown via pandoc

pandoc --from=docx --to=markdown --wrap=none "$1" 2>/dev/null \
  || echo "[docx-to-text: pandoc conversion failed for $1]"
