#!/bin/sh
# Roda o k6 nos dois e salva resumo em results/
cd "$(dirname "$0")"; mkdir -p results
TAG=${TAG:-1cpu}
for app in rust:8001 php:8002; do
  n=${app%%:*}; p=${app##*:}
  k6 run -q --summary-export results/$n-$TAG.json -e BASE=http://localhost:$p -e VUS=${VUS:-50} -e DUR=${DUR:-30s} crud.js > results/$n-$TAG.txt 2>&1
  docker stats --no-stream --format '{{.Name}} cpu={{.CPUPerc}} mem={{.MemUsage}}' laravel-rust-bench-$n-1 >> results/$n-$TAG.txt
done
python3 - "$TAG" <<'EOF'
import json,sys
t=sys.argv[1]
for n in ("rust","php"):
    m=json.load(open(f"results/{n}-{t}.json"))["metrics"]
    d=m["http_req_duration"]; c=m["checks"]
    print(f"{n:5} req/s={m['http_reqs']['rate']:8.0f}  media={d['avg']:7.1f}ms  p95={d['p(95)']:7.1f}ms  p99={d['p(99)']:7.1f}ms  falhas={1-c['value']:.2%}")
    print("     ", open(f"results/{n}-{t}.txt").read().strip().splitlines()[-1])
EOF
