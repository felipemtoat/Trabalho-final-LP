#!/bin/bash
happy Parser.y || exit 1
for f in exemplos/*.lc; do
  echo "== $f"
  cat "$f"
  echo "-> $(runghc Main.hs < "$f" 2>&1 | grep -v CallStack | grep -v 'error, called' | head -1)"
  echo
done
