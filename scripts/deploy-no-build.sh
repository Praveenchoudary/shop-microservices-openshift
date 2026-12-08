#!/usr/bin/env bash
# Deploys without any image build: code is mounted from ConfigMaps into stock images.
# Works even if the cluster's internal registry has no storage.
set -euo pipefail
cd "$(dirname "$0")/.."

oc new-project shop 2>/dev/null || oc project shop
oc create configmap backend-code   --from-file=backend/app.py --dry-run=client -o yaml | oc apply -f -
oc create configmap frontend-files --from-file=frontend/default.conf --from-file=frontend/index.html --dry-run=client -o yaml | oc apply -f -
oc apply -f k8s/backends.yaml
oc apply -f k8s/frontend.yaml
oc apply -f k8s/route.yaml

oc get pods
echo "== Open this address in your browser: =="
echo "http://$(oc get route frontend -o jsonpath='{.spec.host}')"
