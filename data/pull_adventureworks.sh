#!/usr/bin/env bash
# AdventureWorks DW table extracts (public Microsoft sample warehouse, exported
# by datawizardsai/AdventureworksDW). UTF-16LE, pipe-delimited, no header.
# Usage: bash data/pull_adventureworks.sh [out_dir]
set -euo pipefail
OUT="${1:-data}"; mkdir -p "$OUT"
BASE="https://raw.githubusercontent.com/datawizardsai/AdventureworksDW/main"
for t in DimDate DimProduct DimProductSubcategory DimProductCategory DimCustomer DimGeography \
         DimSalesTerritory DimPromotion FactInternetSales DimSalesReason FactInternetSalesReason; do
  echo "pulling $t"
  curl -sL "$BASE/$t.csv" -o "$OUT/$t.raw"
  python3 - "$OUT/$t.raw" "$OUT/$t.csv" <<'PY'
import csv, sys
src, dst = sys.argv[1], sys.argv[2]
text = open(src, 'rb').read().decode('utf-16-le').lstrip('\ufeff')
rows = [l.rstrip('\r').split('|') for l in text.split('\n') if l.strip()]
n = max(len(r) for r in rows)
rows = [(r + [''] * n)[:n] for r in rows]
with open(dst, 'w', newline='', encoding='utf-8') as fh:
    w = csv.writer(fh); w.writerow(['col%d' % i for i in range(n)]); w.writerows(rows)
PY
  rm -f "$OUT/$t.raw"
done
ls -la "$OUT"
