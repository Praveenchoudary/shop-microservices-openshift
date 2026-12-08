#!/usr/bin/env bash
# Builds the images inside OpenShift from your GitHub repo, then deploys all 4 services.
# Usage: ./scripts/deploy-from-git.sh https://github.com/<you>/<repo>.git [branch]
set -euo pipefail
GIT_URL="${1:?Usage: $0 <git-url> [branch]}"
BRANCH="${2:-main}"

oc new-project shop 2>/dev/null || oc project shop

echo "== Creating builds from $GIT_URL ($BRANCH) =="
oc new-build "$GIT_URL#$BRANCH" --context-dir=backend  --strategy=docker --name=backend
oc new-build "$GIT_URL#$BRANCH" --context-dir=frontend --strategy=docker --name=frontend

echo "== Waiting for builds (the first one can take a few minutes) =="
oc logs -f bc/backend  || true
oc logs -f bc/frontend || true
for b in backend frontend; do
  phase=$(oc get build "$b-1" -o jsonpath='{.status.phase}')
  [ "$phase" = "Complete" ] || { echo "Build $b-1 ended with phase: $phase"; exit 1; }
done

echo "== Deploying services =="
for s in users products orders; do
  oc new-app backend:latest --name="$s" -e SERVICE="$s"
  oc scale deployment/"$s" --replicas=2
  oc label deployment/"$s" app.kubernetes.io/part-of=shop --overwrite
done
oc new-app frontend:latest --name=frontend
oc label deployment/frontend app.kubernetes.io/part-of=shop --overwrite
oc expose service/frontend

echo "== Done. Open this address in your browser: =="
echo "http://$(oc get route frontend -o jsonpath='{.spec.host}')"
