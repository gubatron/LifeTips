#!/usr/bin/env bash
# Build the LifeTips book (PDF and/or EPUB) from the chapter .asciidoc files.
#
# The website chapters start with a document title and carry GitHub-only
# navigation lines (xref-only lines linking the chapters) and horizontal
# rules. For the book, chapters become level-1 sections under the single
# book title, so this script generates cleaned copies in build/ without
# touching the sources:
#   - strip nav lines and standalone horizontal rules
#   - shift headings down one level (= Title -> == Title, == Tip -> === Tip)
#
# Usage: scripts/build-book.sh <pdf|epub|both> [output-file]
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p build

clean_chapter() {
  sed -e '/^xref:.*\.asciidoc\[/d' \
      -e "/^'''$/d" \
      -e 's/^== /@H2@/' \
      -e 's/^= /== /' \
      -e 's/^@H2@/=== /' \
      "$1" > "$2"
}

for ch in time body mind money work people; do
  clean_chapter "$ch.asciidoc" "build/$ch.asciidoc"
done

# contributors.asciidoc carries its own top heading; book.asciidoc adds the
# chapter title itself, so drop the file's (shifted) heading along with nav.
clean_chapter contributors.asciidoc build/contributors.asciidoc.tmp
sed -e '/^=== ✍️ Contributors$/d' build/contributors.asciidoc.tmp > build/contributors.asciidoc
rm -f build/contributors.asciidoc.tmp

theme_args=()
if [ -f /usr/share/fonts/truetype/openmoji/OpenMoji-black-glyf.ttf ]; then
  # Lets chapter emoji render in the PDF (installed in CI via fonts-noto-emoji).
  # GEM_FONTS_DIR keeps the bundled asciidoctor-pdf fonts (Noto Serif etc.)
  # registered while adding the emoji font directory.
  theme_args=(-a pdf-theme=theme/book-theme.yml
              -a pdf-fontsdir="/usr/share/fonts/truetype/openmoji,GEM_FONTS_DIR")
fi

out="${2:-}"
case "${1:-both}" in
  pdf)
    asciidoctor-pdf "${theme_args[@]}" book.asciidoc -o "${out:-build/LifeTips.pdf}"
    ;;
  epub)
    asciidoctor-epub3 book.asciidoc -o "${out:-build/LifeTips.epub}"
    ;;
  both)
    asciidoctor-pdf "${theme_args[@]}" book.asciidoc -o build/LifeTips.pdf
    asciidoctor-epub3 book.asciidoc -o build/LifeTips.epub
    ;;
  *)
    echo "usage: $0 <pdf|epub|both> [output-file]" >&2
    exit 2
    ;;
esac
