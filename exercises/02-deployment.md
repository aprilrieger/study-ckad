# Exercises: Application Deployment

## Exercise 2.1: Rolling Update

**Scenario:**
1. Create a deployment named `web` with image `nginx:1.19` and 3 replicas
2. Update the image to `nginx:1.20` 
3. Check rollout status
4. View rollout history
5. Rollback to the previous version

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- `k create deploy web --image=nginx:1.19 --replicas=3`
- `k set image deploy/web nginx=nginx:1.20`
- `k rollout status/history/undo`

</details>

<details>
<summary>Solution</summary>

```bash
# Create
k create deploy web --image=nginx:1.19 --replicas=3

# Update
k set image deploy/web nginx=nginx:1.20

# Check status
k rollout status deploy/web

# View history
k rollout history deploy/web

# Rollback
k rollout undo deploy/web

# Verify
k describe deploy web | grep Image
```

</details>

---

## Exercise 2.2: Deployment Strategy

**Scenario:**
Create a deployment named `app` with:
- Image: `nginx:1.19`
- 4 replicas
- RollingUpdate strategy with maxSurge=1 and maxUnavailable=1

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- Generate base YAML with `--dry-run=client -o yaml`
- Add strategy section under spec

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: app
spec:
  replicas: 4
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 1
  selector:
    matchLabels:
      app: app
  template:
    metadata:
      labels:
        app: app
    spec:
      containers:
      - name: nginx
        image: nginx:1.19
```

</details>

---

## Exercise 2.3: Rollback to Specific Revision

**Scenario:**
1. Create deployment `myapp` with image `nginx:1.18`
2. Update to `nginx:1.19`
3. Update to `nginx:1.20`
4. Rollback to revision 1 (not just previous)

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- `k rollout history deploy/myapp` shows revisions
- `k rollout undo deploy/myapp --to-revision=1`

</details>

<details>
<summary>Solution</summary>

```bash
# Create and update
k create deploy myapp --image=nginx:1.18
k set image deploy/myapp nginx=nginx:1.19
k set image deploy/myapp nginx=nginx:1.20

# Check history
k rollout history deploy/myapp

# Rollback to revision 1
k rollout undo deploy/myapp --to-revision=1

# Verify
k rollout history deploy/myapp
k describe deploy myapp | grep Image
```

</details>

---

## Exercise 2.4: Scale Deployment

**Scenario:**
1. Create deployment `scale-test` with image `nginx` and 2 replicas
2. Scale to 5 replicas using kubectl
3. Scale to 3 replicas by editing the deployment

**Time target:** 3 minutes

<details>
<summary>Hints</summary>

- `k scale deploy/scale-test --replicas=5`
- `k edit deploy/scale-test` or `k patch`

</details>

<details>
<summary>Solution</summary>

```bash
# Create
k create deploy scale-test --image=nginx --replicas=2

# Scale to 5
k scale deploy/scale-test --replicas=5

# Scale to 3 (multiple ways)
k scale deploy/scale-test --replicas=3
# OR
k patch deploy scale-test -p '{"spec":{"replicas":3}}'
# OR
k edit deploy scale-test  # change replicas field

# Verify
k get deploy scale-test
```

</details>

---

## Exercise 2.5: Pause and Resume Rollout

**Scenario:**
1. Create deployment `staged` with image `nginx:1.19` and 3 replicas
2. Pause the rollout
3. Make two changes: update image to `nginx:1.20` AND add resource limit of 200m CPU
4. Resume the rollout (both changes apply at once)

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- `k rollout pause deploy/staged`
- `k set image ...` and `k set resources ...`
- `k rollout resume deploy/staged`

</details>

<details>
<summary>Solution</summary>

```bash
# Create
k create deploy staged --image=nginx:1.19 --replicas=3

# Pause
k rollout pause deploy/staged

# Make multiple changes
k set image deploy/staged nginx=nginx:1.20
k set resources deploy/staged -c nginx --limits=cpu=200m

# Resume (applies both changes in one rollout)
k rollout resume deploy/staged

# Check
k rollout status deploy/staged
k describe deploy staged
```

</details>

---

## Exercise 2.6: Canary Deployment

**Scenario:**
1. Create deployment `app-stable` with image `nginx:1.19`, 3 replicas, label `app=myapp,version=stable`
2. Create deployment `app-canary` with image `nginx:1.20`, 1 replica, label `app=myapp,version=canary`
3. Create a service `app-svc` that routes to both (selects `app=myapp`)

This gives you 75% stable, 25% canary traffic.

**Time target:** 6 minutes

<details>
<summary>Hints</summary>

- Service selector should only include the common label `app=myapp`
- Both deployments need `app=myapp` label on pods

</details>

<details>
<summary>Solution</summary>

```yaml
# app-stable.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: app-stable
spec:
  replicas: 3
  selector:
    matchLabels:
      app: myapp
      version: stable
  template:
    metadata:
      labels:
        app: myapp
        version: stable
    spec:
      containers:
      - name: nginx
        image: nginx:1.19
---
# app-canary.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: app-canary
spec:
  replicas: 1
  selector:
    matchLabels:
      app: myapp
      version: canary
  template:
    metadata:
      labels:
        app: myapp
        version: canary
    spec:
      containers:
      - name: nginx
        image: nginx:1.20
---
# service.yaml
apiVersion: v1
kind: Service
metadata:
  name: app-svc
spec:
  selector:
    app: myapp  # selects both stable and canary
  ports:
  - port: 80
    targetPort: 80
```

Verify traffic split:
```bash
# Run multiple times, should see responses from both versions
for i in {1..10}; do k exec -it app-stable-xxx -- curl -s app-svc | head -1; done
```

</details>
