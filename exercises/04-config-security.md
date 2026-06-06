# Exercises: Application Environment, Configuration & Security

This is the highest-weighted domain (25%). Master these!

## Exercise 4.1: ConfigMap from Literals

**Scenario:**
1. Create a ConfigMap named `app-config` with:
   - `DB_HOST=mysql`
   - `DB_PORT=3306`
2. Create a pod `app` that uses these as environment variables

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- `k create cm app-config --from-literal=DB_HOST=mysql --from-literal=DB_PORT=3306`
- Use `envFrom` or individual `env` with `configMapKeyRef`

</details>

<details>
<summary>Solution</summary>

```bash
# Create ConfigMap
k create cm app-config --from-literal=DB_HOST=mysql --from-literal=DB_PORT=3306
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: app
spec:
  containers:
  - name: app
    image: busybox
    command: ["sh", "-c", "echo $DB_HOST:$DB_PORT && sleep 3600"]
    envFrom:
    - configMapRef:
        name: app-config
```

Verify:
```bash
k logs app
# Output: mysql:3306
```

</details>

---

## Exercise 4.2: ConfigMap as Volume

**Scenario:**
1. Create a ConfigMap `nginx-config` from this content:
   ```
   server {
       listen 8080;
       location / {
           return 200 'Custom config works!';
       }
   }
   ```
2. Mount it in an nginx pod at `/etc/nginx/conf.d/`

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- Create file first, then `k create cm nginx-config --from-file=default.conf=./nginx.conf`
- Mount as volume

</details>

<details>
<summary>Solution</summary>

```bash
# Create config file
cat <<EOF > custom.conf
server {
    listen 8080;
    location / {
        return 200 'Custom config works!';
    }
}
EOF

# Create ConfigMap
k create cm nginx-config --from-file=default.conf=custom.conf
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: nginx-custom
spec:
  containers:
  - name: nginx
    image: nginx
    ports:
    - containerPort: 8080
    volumeMounts:
    - name: config
      mountPath: /etc/nginx/conf.d
  volumes:
  - name: config
    configMap:
      name: nginx-config
```

Verify:
```bash
k exec nginx-custom -- curl localhost:8080
# Output: Custom config works!
```

</details>

---

## Exercise 4.3: Secrets

**Scenario:**
1. Create a Secret named `db-creds` with:
   - `username=admin`
   - `password=supersecret`
2. Create a pod that mounts this secret as files at `/etc/secrets`
3. Verify the files exist and contain the values

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- `k create secret generic db-creds --from-literal=username=admin --from-literal=password=supersecret`
- Mount as volume with `readOnly: true`

</details>

<details>
<summary>Solution</summary>

```bash
# Create Secret
k create secret generic db-creds --from-literal=username=admin --from-literal=password=supersecret
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secret-pod
spec:
  containers:
  - name: app
    image: busybox
    command: ["sh", "-c", "cat /etc/secrets/username; echo; cat /etc/secrets/password; sleep 3600"]
    volumeMounts:
    - name: secrets
      mountPath: /etc/secrets
      readOnly: true
  volumes:
  - name: secrets
    secret:
      secretName: db-creds
```

Verify:
```bash
k logs secret-pod
# Output:
# admin
# supersecret
```

</details>

---

## Exercise 4.4: Secret as Environment Variable

**Scenario:**
1. Using the `db-creds` secret from previous exercise
2. Create a pod that exposes `password` as env var `DB_PASSWORD`
3. Print the environment variable

**Time target:** 3 minutes

<details>
<summary>Hints</summary>

- Use `secretKeyRef` instead of `configMapKeyRef`

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secret-env-pod
spec:
  containers:
  - name: app
    image: busybox
    command: ["sh", "-c", "echo $DB_PASSWORD && sleep 3600"]
    env:
    - name: DB_PASSWORD
      valueFrom:
        secretKeyRef:
          name: db-creds
          key: password
```

</details>

---

## Exercise 4.5: Resource Limits

**Scenario:**
Create a pod `resource-pod` with:
- Image: `nginx`
- Request: 64Mi memory, 100m CPU
- Limit: 128Mi memory, 200m CPU

**Time target:** 3 minutes

<details>
<summary>Hints</summary>

- Resources go under `container.resources`
- `requests` and `limits` are siblings

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: resource-pod
spec:
  containers:
  - name: nginx
    image: nginx
    resources:
      requests:
        memory: "64Mi"
        cpu: "100m"
      limits:
        memory: "128Mi"
        cpu: "200m"
```

Verify:
```bash
k describe pod resource-pod | grep -A6 Limits
```

</details>

---

## Exercise 4.6: SecurityContext - Run as Non-Root

**Scenario:**
Create a pod `secure-pod` that:
- Uses image `busybox`
- Runs as user ID 1000
- Runs as group ID 3000
- Cannot escalate privileges
- Has read-only root filesystem

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- `securityContext` at pod level for user/group
- `securityContext` at container level for privilege escalation and read-only fs

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: secure-pod
spec:
  securityContext:
    runAsUser: 1000
    runAsGroup: 3000
  containers:
  - name: app
    image: busybox
    command: ["sh", "-c", "id && sleep 3600"]
    securityContext:
      allowPrivilegeEscalation: false
      readOnlyRootFilesystem: true
```

Verify:
```bash
k logs secure-pod
# Output: uid=1000 gid=3000 groups=3000
```

</details>

---

## Exercise 4.7: ServiceAccount

**Scenario:**
1. Create a ServiceAccount named `app-sa`
2. Create a pod `sa-pod` that uses this ServiceAccount
3. Disable automatic token mounting

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- `k create sa app-sa`
- `serviceAccountName` and `automountServiceAccountToken` in pod spec

</details>

<details>
<summary>Solution</summary>

```bash
k create sa app-sa
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: sa-pod
spec:
  serviceAccountName: app-sa
  automountServiceAccountToken: false
  containers:
  - name: app
    image: nginx
```

Verify:
```bash
k get pod sa-pod -o yaml | grep serviceAccount
k exec sa-pod -- ls /var/run/secrets/kubernetes.io/serviceaccount
# Should fail or be empty
```

</details>

---

## Exercise 4.8: Network Policy - Deny All

**Scenario:**
1. Create namespace `secure-ns`
2. Create a NetworkPolicy that denies all ingress traffic to pods in this namespace
3. Create a pod to test it

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- Empty `podSelector` means "all pods"
- `policyTypes: [Ingress]` with no `ingress` rules = deny all

</details>

<details>
<summary>Solution</summary>

```bash
k create ns secure-ns
```

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all
  namespace: secure-ns
spec:
  podSelector: {}
  policyTypes:
  - Ingress
```

Test:
```bash
k run test-pod --image=nginx -n secure-ns
k run client --image=busybox -n secure-ns -- sleep 3600

# This should fail/timeout (if CNI supports NetworkPolicy)
k exec -n secure-ns client -- wget -qO- --timeout=2 test-pod
```

Note: Minikube default CNI doesn't enforce NetworkPolicy. Use `minikube start --cni=calico` for testing.

</details>

---

## Exercise 4.9: Network Policy - Allow Specific

**Scenario:**
Create a NetworkPolicy in namespace `app-ns` that:
- Applies to pods with label `app=backend`
- Allows ingress only from pods with label `app=frontend`
- Only on port 8080

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- `podSelector` selects which pods the policy applies to
- `ingress.from.podSelector` selects allowed sources
- `ingress.ports` specifies allowed ports

</details>

<details>
<summary>Solution</summary>

```bash
k create ns app-ns
```

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-frontend
  namespace: app-ns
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
      port: 8080
```

</details>

---

## Exercise 4.10: Combined Challenge

**Scenario:**
Create a complete application setup:

1. ConfigMap `app-config` with `LOG_LEVEL=debug`
2. Secret `app-secret` with `API_KEY=abc123`
3. ServiceAccount `app-sa`
4. Pod `complete-app` that:
   - Uses the ServiceAccount
   - Has ConfigMap values as env vars
   - Has Secret mounted at `/etc/secrets`
   - Runs as user 1000
   - Requests 64Mi memory
   - Has a readiness probe on port 80

**Time target:** 10 minutes

<details>
<summary>Solution</summary>

```bash
k create cm app-config --from-literal=LOG_LEVEL=debug
k create secret generic app-secret --from-literal=API_KEY=abc123
k create sa app-sa
```

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: complete-app
spec:
  serviceAccountName: app-sa
  securityContext:
    runAsUser: 1000
  containers:
  - name: app
    image: nginx
    ports:
    - containerPort: 80
    envFrom:
    - configMapRef:
        name: app-config
    volumeMounts:
    - name: secrets
      mountPath: /etc/secrets
      readOnly: true
    resources:
      requests:
        memory: "64Mi"
    readinessProbe:
      httpGet:
        path: /
        port: 80
      initialDelaySeconds: 5
      periodSeconds: 5
  volumes:
  - name: secrets
    secret:
      secretName: app-secret
```

Verify:
```bash
k describe pod complete-app
k exec complete-app -- env | grep LOG_LEVEL
k exec complete-app -- cat /etc/secrets/API_KEY
```

</details>
