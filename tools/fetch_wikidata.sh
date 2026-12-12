#!/bin/sh
# Wikidata sorgularını çalıştırır: tools/wikidata_queries/*.rq → <klasör>/wd_<ad>.json
# Kullanım: sh tools/fetch_wikidata.sh /tmp/wd && python3 tools/import_wikidata.py /tmp/wd
# Not: import_wikidata.py, Türkçe tür adlarını tanımak için aynı klasörde tr_50k.txt arar:
#   https://raw.githubusercontent.com/hermitdave/FrequencyWords/master/content/2018/tr/tr_50k.txt
# Dünya ünlüleri sorgusu zaman aşımına düşebilir; meslek meslek bölünmüş parçalar
# wd_dunyakisi__<meslek>.json adıyla aynı klasöre konabilir (içe aktarıcı birleştirir).
set -e
OUT="${1:-./wd}"
mkdir -p "$OUT"
DIR="$(dirname "$0")/wikidata_queries"
for f in "$DIR"/*.rq; do
  n=$(basename "$f" .rq)
  echo "$n"
  curl -s -m 180 -G "https://query.wikidata.org/sparql" --data-urlencode "query@$f" \
    -H "Accept: application/sparql-results+json" \
    -H "User-Agent: cengel-bulmaca-generator/1.0" -o "$OUT/wd_$n.json"
  sleep 5
done
