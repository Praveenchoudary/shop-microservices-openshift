# Shop: 4 microservices on OpenShift

```
Browser --> Route --> frontend (nginx: web page + proxy)
                         |-- /api/users    --> users    (2 pods)
                         |-- /api/products --> products (2 pods)
                         '-- /api/orders   --> orders   (2 pods) --> calls users + products
```

| Folder | What it is |
|---|---|
| `backend/` | One small Python service (standard library only). The `SERVICE` variable makes it act as `users`, `products` or `orders` |
| `frontend/` | nginx with a web page and `/api/*` proxy rules |
| `k8s/` | Plain Kubernetes YAML (used by the no-build path) plus an OpenShift Route |
| `scripts/` | Deploy and cleanup scripts |

## 1. Push to GitHub

```bash
cd shop-microservices
git init
git add .
git commit -m "Shop microservices"
git branch -M main
git remote add origin https://github.com/<your-user>/<your-repo>.git
git push -u origin main
```

Use a **public** repo so OpenShift can clone it without credentials.

## 2. Deploy on OpenShift

Log in first: `oc login ...` (or `export KUBECONFIG=/path/to/kubeconfig`).

**Option A: build from GitHub (the OpenShift way).** Needs the cluster's internal registry to have storage.

```bash
./scripts/deploy-from-git.sh https://github.com/<your-user>/<your-repo>.git main
```

**Option B: no builds.** Works without registry storage.

```bash
./scripts/deploy-no-build.sh
```

Both print the app's address at the end.

## 3. Open it

Open the printed address, click Users, Products and Orders, and reload a few times. The `pod` name changes between replicas.

In the OpenShift console, switch to the **Developer** perspective, choose project **shop**, then **Topology** to see the four services as one application.

On the E2E nested lab, your laptop needs an SSH tunnel and a hosts-file line for the route name before the address opens.

## Useful commands

```bash
oc get pods
oc logs deployment/orders
oc scale deployment/orders --replicas=4
oc delete pod -l app=users
```

## Clean up

```bash
./scripts/cleanup.sh
```

## On plain Kubernetes

Use Option B's manifests: create the two ConfigMaps (see `scripts/deploy-no-build.sh`), run `kubectl apply -f k8s/backends.yaml -f k8s/frontend.yaml`, skip `route.yaml`, and run `kubectl port-forward svc/frontend 8080:8080`.
