#!/bin/sh
# Run from any machine that can reach server 1. Usage: ./verify.sh <INFRA_IP>
INFRA=${1:?usage: ./verify.sh <INFRA_IP>}
echo "== Services registered in Consul (name -> address:port) =="
for s in auth client livreur; do
  curl -s "http://$INFRA:8500/v1/health/service/$s" | python3 -c "
import sys, json
for i in json.load(sys.stdin):
    st = [c['Status'] for c in i['Checks'] if c['CheckID'].startswith('service:')]
    print('  $s ->', i['Service']['Address'] + ':' + str(i['Service']['Port']), st)"
done
echo "== Through Traefik (port 8088) =="
echo -n "  POST /api/auth/login/ (expect 400/401, proves routing): "
curl -s -o /dev/null -w "%{http_code}\n" -X POST "http://$INFRA:8088/api/auth/login/" -H 'Content-Type: application/json' -d '{}'
echo -n "  GET /api/demandes/ without token (expect 401): "
curl -s -o /dev/null -w "%{http_code}\n" "http://$INFRA:8088/api/demandes/"
echo -n "  GET /api/stock/ without token (expect 401): "
curl -s -o /dev/null -w "%{http_code}\n" "http://$INFRA:8088/api/stock/"
echo -n "  GET /api/catalogue/ without token (expect 401; 404 = livreur not re-registered): "
curl -s -o /dev/null -w "%{http_code}\n" "http://$INFRA:8088/api/catalogue/"
