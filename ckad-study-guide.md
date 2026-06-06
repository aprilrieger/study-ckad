# CKAD Study Guide

## Exam Overview

- **Duration:** 2 hours
- **Format:** Performance-based (hands-on tasks in real clusters)
- **Passing Score:** 66%
- **Retake:** One free retake included
- **Environment:** Remote proctored, open book (kubernetes.io docs only)

### Domain Weights

| Domain | Weight |
|--------|--------|
| Application Design & Build | 20% |
| Application Deployment | 20% |
| Application Observability & Maintenance | 15% |
| Application Environment, Configuration & Security | 25% |
| Services & Networking | 20% |

---

## Quick Reference Cheat Sheet

### Essential Shortcuts

```bash
# Set up aliases (add to ~/.bashrc during exam)
alias k=kubectl
alias kn='kubectl config set-context --current --namespace'
alias kgp='kubectl get pods'
alias kgs='kubectl get svc'
alias kgd='kubectl get deploy'

# Enable autocompletion
source <(kubectl completion bash)
complete -F __start_kubectl k

# Set default namespace for session
kubectl config set-context --current --namespace=<namespace>
```

### Imperative Commands (Time Savers)

```bash
# Pods
k run nginx --image=nginx --port=80
k run nginx --image=nginx --dry-run=client -o yaml > pod.yaml
k run busybox --image=busybox --rm -it --restart=Never -- /bin/sh

# Deployments
k create deploy nginx --image=nginx --replicas=3
k create deploy nginx --image=nginx --dry-run=client -o yaml > deploy.yaml
k scale deploy nginx --replicas=5
k set image deploy/nginx nginx=nginx:1.19

# Services
k expose pod nginx --port=80 --target-port=80 --name=nginx-svc
k expose deploy nginx --port=80 --type=NodePort
k create svc clusterip nginx --tcp=80:80

# ConfigMaps & Secrets
k create cm app-config --from-literal=key1=value1 --from-file=config.txt
k create secret generic app-secret --from-literal=password=secret123

# Jobs & CronJobs
k create job my-job --image=busybox -- /bin/sh -c "echo hello"
k create cronjob my-cron --image=busybox --schedule="*/5 * * * *" -- /bin/sh -c "date"

# ServiceAccount
k create sa my-sa

# Resource Quota & LimitRange
k create quota my-quota --hard=pods=10,cpu=4,memory=8Gi

# Ingress
k create ingress my-ingress --rule="host/path=service:port"
```

### Debugging Commands

```bash
# Logs
k logs pod-name
k logs pod-name -c container-name    # specific container
k logs pod-name --previous           # previous instance
k logs -f pod-name                   # follow/stream
k logs -l app=nginx                  # by label

# Exec into container
k exec -it pod-name -- /bin/sh
k exec -it pod-name -c container-name -- /bin/sh

# Describe & Events
k describe pod pod-name
k get events --sort-by=.metadata.creationTimestamp

# Resource usage
k top pods
k top nodes

# Debug with ephemeral container
k debug pod-name -it --image=busybox
```

### YAML Generation Shortcuts

```bash
# Generate base YAML, then edit
k run nginx --image=nginx --dry-run=client -o yaml > pod.yaml
k create deploy nginx --image=nginx --dry-run=client -o yaml > deploy.yaml

# Explain fields
k explain pod.spec.containers
k explain pod.spec.containers.resources --recursive
```

---

## Domain 1: Application Design & Build (20%)

### 1.1 Define, Build, and Modify Container Images

**Dockerfile basics:**

```dockerfile
FROM python:3.9-slim
WORKDIR /app
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY . .
EXPOSE 8080
USER 1000
CMD ["python", "app.py"]
```

**Multi-stage build (smaller images):**

```dockerfile
# Build stage
FROM golang:1.21 AS builder
WORKDIR /app
COPY . .
RUN CGO_ENABLED=0 go build -o myapp

# Runtime stage
FROM alpine:3.18
COPY --from=builder /app/myapp /myapp
CMD ["/myapp"]
```

**Build commands:**

```bash
docker build -t myapp:v1 .
docker tag myapp:v1 registry/myapp:v1
docker push registry/myapp:v1
```

### 1.2 Jobs and CronJobs

**Job (run to completion):**

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: pi-job
spec:
  completions: 3          # run 3 times total
  parallelism: 2          # run 2 at a time
  backoffLimit: 4         # retries before marking failed
  activeDeadlineSeconds: 100
  template:
    spec:
      restartPolicy: Never  # or OnFailure
      containers:
      - name: pi
        image: perl
        command: ["perl", "-Mbignum=bpi", "-wle", "print bpi(2000)"]
```

**CronJob:**

```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: backup-cron
spec:
  schedule: "0 2 * * *"   # 2am daily
  concurrencyPolicy: Forbid  # Allow, Forbid, Replace
  successfulJobsHistoryLimit: 3
  failedJobsHistoryLimit: 1
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: OnFailure
          containers:
          - name: backup
            image: busybox
            command: ["/bin/sh", "-c", "echo backup complete"]
```

**Cron schedule format:** `minute hour day-of-month month day-of-week`

### 1.3 Multi-Container Pod Patterns

**Sidecar (helper container):**

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: app-with-sidecar
spec:
  containers:
  - name: app
    image: nginx
    volumeMounts:
    - name: logs
      mountPath: /var/log/nginx
  - name: log-shipper
    image: busybox
    command: ["/bin/sh", "-c", "tail -f /logs/access.log"]
    volumeMounts:
    - name: logs
      mountPath: /logs
  volumes:
  - name: logs
    emptyDir: {}
```

**Init Container (runs before main containers):**

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: app-with-init
spec:
  initContainers:
  - name: wait-for-db
    image: busybox
    command: ['sh', '-c', 'until nc -z db-svc 5432; do sleep 2; done']
  containers:
  - name: app
    image: myapp
```

### 1.4 Volumes

**emptyDir (ephemeral, shared between containers):**

```yaml
volumes:
- name: cache
  emptyDir: {}
```

**hostPath (node filesystem - use carefully):**

```yaml
volumes:
- name: host-data
  hostPath:
    path: /data
    type: DirectoryOrCreate
```

**PersistentVolumeClaim:**

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: my-pvc
spec:
  accessModes:
    - ReadWriteOnce
  resources:
    requests:
      storage: 1Gi
  storageClassName: standard
---
# In pod spec:
volumes:
- name: data
  persistentVolumeClaim:
    claimName: my-pvc
```

---

## Domain 2: Application Deployment (20%)

### 2.1 Deployments and Rolling Updates

**Deployment with strategy:**

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx
spec:
  replicas: 3
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1        # max pods over desired during update
      maxUnavailable: 0  # max pods unavailable during update
  selector:
    matchLabels:
      app: nginx
  template:
    metadata:
      labels:
        app: nginx
    spec:
      containers:
      - name: nginx
        image: nginx:1.19
        ports:
        - containerPort: 80
        resources:
          requests:
            cpu: 100m
            memory: 128Mi
          limits:
            cpu: 200m
            memory: 256Mi
```

**Rollout commands:**

```bash
# Update image
k set image deploy/nginx nginx=nginx:1.20

# Check rollout status
k rollout status deploy/nginx

# View history
k rollout history deploy/nginx
k rollout history deploy/nginx --revision=2

# Rollback
k rollout undo deploy/nginx
k rollout undo deploy/nginx --to-revision=1

# Pause/Resume (for batched changes)
k rollout pause deploy/nginx
k set image deploy/nginx nginx=nginx:1.20
k set resources deploy/nginx -c nginx --limits=cpu=200m
k rollout resume deploy/nginx
```

### 2.2 Blue/Green and Canary Deployments

**Blue/Green (service selector switch):**

```bash
# Deploy green version
k create deploy nginx-green --image=nginx:1.20

# Switch service to green
k patch svc nginx -p '{"spec":{"selector":{"version":"green"}}}'

# If good, delete blue; if bad, switch back
```

**Canary (partial traffic):**

```bash
# Run 1 canary pod alongside 3 stable pods
# Service selects both via shared label
k scale deploy nginx-stable --replicas=3
k scale deploy nginx-canary --replicas=1
```

### 2.3 Helm Basics

```bash
# Add repo
helm repo add bitnami https://charts.bitnami.com/bitnami
helm repo update

# Search
helm search repo nginx

# Install
helm install my-release bitnami/nginx
helm install my-release bitnami/nginx -f values.yaml
helm install my-release bitnami/nginx --set replicaCount=3

# List releases
helm list

# Upgrade
helm upgrade my-release bitnami/nginx --set replicaCount=5

# Rollback
helm rollback my-release 1

# Uninstall
helm uninstall my-release
```

---

## Domain 3: Application Observability & Maintenance (15%)

### 3.1 Probes

**Liveness (restart if fails):**

```yaml
livenessProbe:
  httpGet:
    path: /healthz
    port: 8080
  initialDelaySeconds: 15
  periodSeconds: 10
  failureThreshold: 3
```

**Readiness (remove from service if fails):**

```yaml
readinessProbe:
  httpGet:
    path: /ready
    port: 8080
  initialDelaySeconds: 5
  periodSeconds: 5
```

**Startup (disable other probes until success):**

```yaml
startupProbe:
  httpGet:
    path: /healthz
    port: 8080
  failureThreshold: 30
  periodSeconds: 10
```

**Probe types:**

```yaml
# HTTP
httpGet:
  path: /health
  port: 8080

# TCP
tcpSocket:
  port: 3306

# Command
exec:
  command:
  - cat
  - /tmp/healthy
```

### 3.2 Logging and Debugging

```bash
# Basic logs
k logs pod-name
k logs pod-name -c container-name
k logs pod-name --all-containers

# Stream logs
k logs -f pod-name

# Previous instance (after restart)
k logs pod-name --previous

# Last N lines
k logs pod-name --tail=100

# Since time
k logs pod-name --since=1h

# By label
k logs -l app=nginx --all-containers
```

### 3.3 Monitoring

```bash
# Resource usage (requires metrics-server)
k top pods
k top pods --containers
k top nodes

# Sort by CPU/memory
k top pods --sort-by=cpu
k top pods --sort-by=memory
```

### 3.4 Debugging Pods

```bash
# Describe for events and status
k describe pod pod-name

# Get events
k get events --field-selector involvedObject.name=pod-name

# Exec into running container
k exec -it pod-name -- /bin/sh

# Debug with ephemeral container
k debug pod-name -it --image=busybox --target=container-name

# Copy files
k cp pod-name:/path/to/file ./local-file
k cp ./local-file pod-name:/path/to/file
```

---

## Domain 4: Application Environment, Configuration & Security (25%)

### 4.1 ConfigMaps

**Create:**

```bash
# From literals
k create cm app-config --from-literal=DB_HOST=mysql --from-literal=DB_PORT=3306

# From file
k create cm app-config --from-file=config.properties

# From env file
k create cm app-config --from-env-file=config.env
```

**Use in Pod:**

```yaml
# As environment variables
env:
- name: DB_HOST
  valueFrom:
    configMapKeyRef:
      name: app-config
      key: DB_HOST

# All keys as env vars
envFrom:
- configMapRef:
    name: app-config

# As volume
volumes:
- name: config
  configMap:
    name: app-config
containers:
- volumeMounts:
  - name: config
    mountPath: /etc/config
```

### 4.2 Secrets

**Create:**

```bash
# Generic
k create secret generic db-secret --from-literal=password=s3cr3t

# Docker registry
k create secret docker-registry regcred \
  --docker-server=registry.io \
  --docker-username=user \
  --docker-password=pass

# TLS
k create secret tls tls-secret --cert=cert.pem --key=key.pem
```

**Use in Pod:**

```yaml
# As environment variable
env:
- name: DB_PASSWORD
  valueFrom:
    secretKeyRef:
      name: db-secret
      key: password

# As volume (files)
volumes:
- name: secrets
  secret:
    secretName: db-secret
containers:
- volumeMounts:
  - name: secrets
    mountPath: /etc/secrets
    readOnly: true
```

### 4.3 ServiceAccounts

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: app-sa
---
# In pod spec:
spec:
  serviceAccountName: app-sa
  automountServiceAccountToken: false  # disable if not needed
```

### 4.4 Resource Requirements

```yaml
containers:
- name: app
  resources:
    requests:      # scheduler uses this
      cpu: 100m    # 0.1 CPU core
      memory: 128Mi
    limits:        # hard cap
      cpu: 500m
      memory: 512Mi
```

**Units:**
- CPU: `100m` = 0.1 cores, `1` = 1 core
- Memory: `128Mi` (mebibytes), `1Gi` (gibibytes)

### 4.5 SecurityContext

**Pod level:**

```yaml
spec:
  securityContext:
    runAsUser: 1000
    runAsGroup: 3000
    fsGroup: 2000
    runAsNonRoot: true
```

**Container level:**

```yaml
containers:
- name: app
  securityContext:
    runAsUser: 1000
    allowPrivilegeEscalation: false
    readOnlyRootFilesystem: true
    capabilities:
      drop:
      - ALL
      add:
      - NET_BIND_SERVICE
```

### 4.6 Network Policies

**Deny all ingress:**

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: deny-all
spec:
  podSelector: {}
  policyTypes:
  - Ingress
```

**Allow specific:**

```yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: allow-frontend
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

**Allow from namespace:**

```yaml
ingress:
- from:
  - namespaceSelector:
      matchLabels:
        name: production
```

---

## Domain 5: Services & Networking (20%)

### 5.1 Services

**ClusterIP (internal only):**

```yaml
apiVersion: v1
kind: Service
metadata:
  name: backend
spec:
  type: ClusterIP
  selector:
    app: backend
  ports:
  - port: 80
    targetPort: 8080
```

**NodePort (external via node IP):**

```yaml
apiVersion: v1
kind: Service
metadata:
  name: web
spec:
  type: NodePort
  selector:
    app: web
  ports:
  - port: 80
    targetPort: 8080
    nodePort: 30080  # optional, auto-assigned if omitted
```

**Headless (direct pod DNS):**

```yaml
spec:
  clusterIP: None
  selector:
    app: db
```

### 5.2 Ingress

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: app-ingress
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
spec:
  ingressClassName: nginx
  rules:
  - host: app.example.com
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
            name: web-svc
            port:
              number: 80
  tls:
  - hosts:
    - app.example.com
    secretName: tls-secret
```

**Path types:**
- `Prefix` - matches path prefix
- `Exact` - exact match only
- `ImplementationSpecific` - depends on ingress controller

### 5.3 DNS

```bash
# Service DNS
<service-name>.<namespace>.svc.cluster.local

# Pod DNS (for headless service)
<pod-name>.<service-name>.<namespace>.svc.cluster.local

# Examples
mysql.default.svc.cluster.local
backend.production.svc.cluster.local
```

---

## Exam Tips

### Time Management

1. **Don't get stuck** - Flag hard questions, return later
2. **Use imperative commands** - Faster than writing YAML from scratch
3. **Copy from docs** - kubernetes.io is allowed, use it
4. **Check namespace** - Many mistakes are wrong namespace

### Before Starting

```bash
# Set up aliases immediately
alias k=kubectl
source <(kubectl completion bash)
complete -F __start_kubectl k

# Set editor
export KUBE_EDITOR=vim
# or
export KUBE_EDITOR=nano
```

### Common Mistakes

1. **Wrong namespace** - Always check `k config get-contexts`
2. **Typos in YAML** - Use `k apply --dry-run=client` first
3. **Forgetting labels** - Services select pods by labels
4. **Resource names** - Case-sensitive, use lowercase

### Bookmark These (Allowed During Exam)

| Topic | URL |
|-------|-----|
| kubectl Cheat Sheet | https://kubernetes.io/docs/reference/kubectl/cheatsheet/ |
| ConfigMaps | https://kubernetes.io/docs/concepts/configuration/configmap/ |
| Secrets | https://kubernetes.io/docs/concepts/configuration/secret/ |
| Network Policies | https://kubernetes.io/docs/concepts/services-networking/network-policies/ |
| Ingress | https://kubernetes.io/docs/concepts/services-networking/ingress/ |
| Jobs | https://kubernetes.io/docs/concepts/workloads/controllers/job/ |
| CronJobs | https://kubernetes.io/docs/concepts/workloads/controllers/cron-jobs/ |
| Probes | https://kubernetes.io/docs/tasks/configure-pod-container/configure-liveness-readiness-startup-probes/ |
| Resource Limits | https://kubernetes.io/docs/concepts/configuration/manage-resources-containers/ |
| Security Context | https://kubernetes.io/docs/tasks/configure-pod-container/security-context/ |
| Volumes | https://kubernetes.io/docs/concepts/storage/volumes/ |
| PVCs | https://kubernetes.io/docs/concepts/storage/persistent-volumes/ |
| ServiceAccounts | https://kubernetes.io/docs/concepts/security/service-accounts/ |
| Helm | https://helm.sh/docs/

---

## Practice Exercises

See `exercises/` folder for hands-on practice scenarios.
