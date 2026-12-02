#!/bin/sh
# Roda o k6 nas três versões e mostra o resumo. Resultados ficam em results/
# Uso: TAG=nome VUS=50 DUR=30s sh bench.sh
cd "$(dirname "$0")"; mkdir -p results
TAG=${TAG:-teste}
for app in ${APPS:-rust:8001 go:8003 php:8002}; do
  n=${app%%:*}; p=${app##*:}
  k6 run -q --summary-export results/$n-$TAG.json -e BASE=http://localhost:$p -e VUS=${VUS:-50} -e DUR=${DUR:-30s} crud.js > results/$n-$TAG.txt 2>&1
  docker stats --no-stream --format "$n cpu={{.CPUPerc}} mem={{.MemUsage}}" "$(docker compose ps -q $n)" >> results/$n-$TAG.txt
done
python3 - "$TAG" <<'EOF'
import json,sys
t=sys.argv[1]
import os
for n in [a.split(":")[0] for a in os.environ.get("APPS","rust:8001 go:8003 php:8002").split()]:
    m=json.load(open(f"results/{n}-{t}.json"))["metrics"]
    d=m["http_req_duration"]; c=m["checks"]
    print(f"{n:5} req/s={m['http_reqs']['rate']:8.0f}  media={d['avg']:7.1f}ms  p95={d['p(95)']:7.1f}ms  p99={d['p(99)']:7.1f}ms  falhas={1-c['value']:.2%}")
    print("     ", open(f"results/{n}-{t}.txt").read().strip().splitlines()[-1])
EOF
