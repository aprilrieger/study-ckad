# Exercises: Services & Networking

## Exercise 5.1: ClusterIP Service

**Scenario:**
1. Create a deployment `backend` with image `nginx` and 2 replicas
2. Expose it as a ClusterIP service on port 80
3. Test connectivity from another pod

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- `k create deploy backend --image=nginx --replicas=2`
- `k expose deploy backend --port=80`

</details>

<details>
<summary>Solution</summary>

```bash
# Create deployment
k create deploy backend --image=nginx --replicas=2

# Expose as ClusterIP (default)
k expose deploy backend --port=80

# Test from another pod
k run test --image=busybox --rm -it --restart=Never -- wget -qO- backend
```

</details>

---

## Exercise 5.2: NodePort Service

**Scenario:**
1. Create a pod `web` with image `nginx`
2. Expose it as a NodePort service on port 80, nodePort 30080

**Time target:** 3 minutes

<details>
<summary>Hints</summary>

- `k expose pod web --type=NodePort --port=80`
- Then edit to set specific nodePort, or use YAML

</details>

<details>
<summary>Solution</summary>

```bash
# Create pod
k run web --image=nginx --port=80

# Expose as NodePort
k expose pod web --type=NodePort --port=80 --name=web-np
```

Or with specific nodePort:
```yaml
apiVersion: v1
kind: Service
metadata:
  name: web-np
spec:
  type: NodePort
  selector:
    run: web
  ports:
  - port: 80
    targetPort: 80
    nodePort: 30080
```

Test with minikube:
```bash
minikube service web-np --url
# Or
curl $(minikube ip):30080
```

</details>

---

## Exercise 5.3: Service with Different Port

**Scenario:**
Create a service that:
- Exposes port 8080 externally
- Forwards to target port 80 on the pod

**Time target:** 3 minutes

<details>
<summary>Hints</summary>

- `--port=8080 --target-port=80`

</details>

<details>
<summary>Solution</summary>

```bash
k run nginx --image=nginx --port=80
k expose pod nginx --port=8080 --target-port=80 --name=nginx-svc

# Test
k run test --image=busybox --rm -it --restart=Never -- wget -qO- nginx-svc:8080
```

</details>

---

## Exercise 5.4: Headless Service

**Scenario:**
1. Create a deployment `db` with image `mysql:5.7` (set MYSQL_ROOT_PASSWORD env var)
2. Create a headless service for it (clusterIP: None)
3. Verify DNS resolution returns pod IPs directly

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- Headless service: `clusterIP: None`
- DNS lookup: `nslookup db-headless`

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: db
spec:
  replicas: 2
  selector:
    matchLabels:
      app: db
  template:
    metadata:
      labels:
        app: db
    spec:
      containers:
      - name: mysql
        image: mysql:5.7
        env:
        - name: MYSQL_ROOT_PASSWORD
          value: "password"
---
apiVersion: v1
kind: Service
metadata:
  name: db-headless
spec:
  clusterIP: None
  selector:
    app: db
  ports:
  - port: 3306
```

Test DNS:
```bash
k run test --image=busybox --rm -it --restart=Never -- nslookup db-headless
# Should return individual pod IPs, not a single cluster IP
```

</details>

---

## Exercise 5.5: Simple Ingress

**Scenario:**
1. Ensure ingress controller is enabled (`minikube addons enable ingress`)
2. Create a deployment `web` with image `nginx`
3. Expose it as ClusterIP service on port 80
4. Create an Ingress that routes `myapp.local/` to the service

**Time target:** 6 minutes

<details>
<summary>Hints</summary>

- `k create ingress myapp --rule="myapp.local/=web:80"`
- Or write YAML with `pathType: Prefix`

</details>

<details>
<summary>Solution</summary>

```bash
# Enable ingress addon
minikube addons enable ingress

# Wait for ingress controller
k get pods -n ingress-nginx

# Create deployment and service
k create deploy web --image=nginx
k expose deploy web --port=80

# Create ingress
k create ingress myapp --rule="myapp.local/=web:80"
```

Or YAML:
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: myapp
spec:
  rules:
  - host: myapp.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: web
            port:
              number: 80
```

Test:
```bash
# Add to /etc/hosts: <minikube-ip> myapp.local
echo "$(minikube ip) myapp.local" | sudo tee -a /etc/hosts
curl myapp.local
```

</details>

---

## Exercise 5.6: Ingress with Multiple Paths

**Scenario:**
Create an Ingress for `shop.local` that routes:
- `/api` → service `api-svc` port 80
- `/` → service `frontend-svc` port 80

Create the necessary deployments and services first.

**Time target:** 8 minutes

<details>
<summary>Hints</summary>

- Multiple `paths` under one host
- Use `pathType: Prefix`

</details>

<details>
<summary>Solution</summary>

```bash
# Create deployments and services
k create deploy api --image=nginx
k expose deploy api --port=80 --name=api-svc

k create deploy frontend --image=nginx
k expose deploy frontend --port=80 --name=frontend-svc
```

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: shop-ingress
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  rules:
  - host: shop.local
    http:
      paths:
      - path: /api
        pathType: Prefix
        backend:
          service:
            name: api-svc
            port:
              number: 80
      - path: /
        pathType: Prefix
        backend:
          service:
            name: frontend-svc
            port:
              number: 80
```

</details>

---

## Exercise 5.7: Ingress with TLS

**Scenario:**
1. Create a self-signed TLS certificate
2. Create a TLS secret from it
3. Create an Ingress that uses TLS for `secure.local`

**Time target:** 6 minutes

<details>
<summary>Hints</summary>

- `openssl req -x509 -nodes -days 365 -newkey rsa:2048 -keyout tls.key -out tls.crt -subj "/CN=secure.local"`
- `k create secret tls tls-secret --cert=tls.crt --key=tls.key`

</details>

<details>
<summary>Solution</summary>

```bash
# Generate self-signed cert
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout tls.key -out tls.crt -subj "/CN=secure.local"

# Create TLS secret
k create secret tls tls-secret --cert=tls.crt --key=tls.key

# Create deployment and service
k create deploy secure-app --image=nginx
k expose deploy secure-app --port=80
```

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: secure-ingress
spec:
  tls:
  - hosts:
    - secure.local
    secretName: tls-secret
  rules:
  - host: secure.local
    http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: secure-app
            port:
              number: 80
```

Test:
```bash
echo "$(minikube ip) secure.local" | sudo tee -a /etc/hosts
curl -k https://secure.local
```

</details>

---

## Exercise 5.8: DNS Resolution

**Scenario:**
1. Create namespace `production`
2. Create a service `db` in namespace `production`
3. From default namespace, access it using full DNS name

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- Full DNS: `<service>.<namespace>.svc.cluster.local`

</details>

<details>
<summary>Solution</summary>

```bash
# Create namespace and service
k create ns production
k run db --image=mysql:5.7 -n production --env=MYSQL_ROOT_PASSWORD=pass
k expose pod db --port=3306 -n production

# Access from default namespace
k run test --image=busybox --rm -it --restart=Never -- \
  nslookup db.production.svc.cluster.local
```

</details>

---

## Exercise 5.9: Service Endpoints

**Scenario:**
1. Create a deployment with 3 replicas
2. Expose it as a service
3. View the endpoints (pod IPs) backing the service
4. Scale down and verify endpoints update

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- `k get endpoints <service-name>`
- `k describe endpoints <service-name>`

</details>

<details>
<summary>Solution</summary>

```bash
# Create deployment and service
k create deploy endpoint-test --image=nginx --replicas=3
k expose deploy endpoint-test --port=80

# View endpoints
k get endpoints endpoint-test
k describe endpoints endpoint-test

# Scale down
k scale deploy endpoint-test --replicas=1

# Verify endpoints updated
k get endpoints endpoint-test
```

</details>

---

## Exercise 5.10: Combined Networking Challenge

**Scenario:**
Build a complete microservices setup:

1. Namespace: `microservices`
2. Frontend deployment (nginx, 2 replicas) exposed as ClusterIP
3. Backend deployment (nginx, 2 replicas) exposed as ClusterIP
4. Ingress routing:
   - `app.local/` → frontend
   - `app.local/api` → backend
5. NetworkPolicy: backend only accepts traffic from frontend

**Time target:** 15 minutes

<details>
<summary>Solution</summary>

```bash
# Create namespace
k create ns microservices

# Frontend
k create deploy frontend --image=nginx --replicas=2 -n microservices
k expose deploy frontend --port=80 -n microservices

# Backend  
k create deploy backend --image=nginx --replicas=2 -n microservices
k expose deploy backend --port=80 -n microservices
```

Ingress:
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: app-ingress
  namespace: microservices
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  rules:
  - host: app.local
    http:
      paths:
      - path: /api
        pathType: Prefix
        backend:
          service:
            name: backend
            port:
              number: 80
      - path: /
        pathType: Prefix
        backend:
          service:
            name: frontend
            port:
              number: 80
```

NetworkPolicy:
```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: backend-policy
  namespace: microservices
spec:
  podSelector:
    matchLabels:
      app: backend
  policyTypes:
  - Ingress
  ingress:
  - from:
    - podSelector:
        matchLabels:
          app: frontend
    ports:
    - protocol: TCP
      port: 80
```

</details>
