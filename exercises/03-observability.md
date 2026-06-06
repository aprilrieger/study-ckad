# Exercises: Application Observability & Maintenance

## Exercise 3.1: Configure Probes

**Scenario:**
Create a pod named `health-check` with:
- Image: `nginx`
- Liveness probe: HTTP GET to `/` on port 80, check every 10s, start after 5s
- Readiness probe: HTTP GET to `/` on port 80, check every 5s, start after 3s

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- Use `k run health-check --image=nginx --dry-run=client -o yaml`
- Add `livenessProbe` and `readinessProbe` under container spec

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: health-check
spec:
  containers:
  - name: nginx
    image: nginx
    ports:
    - containerPort: 80
    livenessProbe:
      httpGet:
        path: /
        port: 80
      initialDelaySeconds: 5
      periodSeconds: 10
    readinessProbe:
      httpGet:
        path: /
        port: 80
      initialDelaySeconds: 3
      periodSeconds: 5
```

Verify:
```bash
k describe pod health-check | grep -A5 Liveness
k describe pod health-check | grep -A5 Readiness
```

</details>

---

## Exercise 3.2: Failing Liveness Probe

**Scenario:**
Create a pod named `liveness-fail` that:
- Uses image `busybox`
- Creates file `/tmp/healthy` on startup
- Deletes the file after 30 seconds
- Has a liveness probe that checks if `/tmp/healthy` exists

Watch the pod restart when the probe fails.

**Time target:** 6 minutes

<details>
<summary>Hints</summary>

- Command: `touch /tmp/healthy; sleep 30; rm /tmp/healthy; sleep 600`
- Liveness probe uses `exec` with `cat /tmp/healthy`

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: liveness-fail
spec:
  containers:
  - name: app
    image: busybox
    command: ["/bin/sh", "-c", "touch /tmp/healthy; sleep 30; rm /tmp/healthy; sleep 600"]
    livenessProbe:
      exec:
        command:
        - cat
        - /tmp/healthy
      initialDelaySeconds: 5
      periodSeconds: 5
```

Watch it:
```bash
k get pod liveness-fail --watch
# After ~35 seconds, you'll see restarts
k describe pod liveness-fail | grep -A10 Events
```

</details>

---

## Exercise 3.3: Debug Failing Pod

**Scenario:**
Create this pod and debug why it's failing:

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: debug-me
spec:
  containers:
  - name: app
    image: busybox
    command: ["cat", "/config/settings.conf"]
```

Find the error and fix it.

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- `k describe pod debug-me`
- `k logs debug-me`
- The file doesn't exist - create a ConfigMap and mount it

</details>

<details>
<summary>Solution</summary>

```bash
# Check what's wrong
k describe pod debug-me
k logs debug-me
# Shows: cat: /config/settings.conf: No such file or directory

# Fix: Create ConfigMap and mount it
k create cm debug-config --from-literal=settings.conf="debug=true"
```

Fixed pod:
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: debug-me-fixed
spec:
  containers:
  - name: app
    image: busybox
    command: ["cat", "/config/settings.conf"]
    volumeMounts:
    - name: config
      mountPath: /config
  volumes:
  - name: config
    configMap:
      name: debug-config
```

</details>

---

## Exercise 3.4: View Logs

**Scenario:**
1. Create a deployment `logger` with image `busybox` running: `while true; do echo "$(date) - Log entry"; sleep 5; done`
2. View the last 10 lines of logs
3. Stream logs in real-time
4. View logs from all pods with label `app=logger`

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- `k logs --tail=10`
- `k logs -f`
- `k logs -l app=logger`

</details>

<details>
<summary>Solution</summary>

```bash
# Create deployment
k create deploy logger --image=busybox -- /bin/sh -c "while true; do echo \"\$(date) - Log entry\"; sleep 5; done"

# Wait for pod to start
k get pods -l app=logger

# Last 10 lines
k logs -l app=logger --tail=10

# Stream logs
k logs -l app=logger -f

# All pods (if scaled)
k scale deploy/logger --replicas=2
k logs -l app=logger --all-containers
```

</details>

---

## Exercise 3.5: Resource Monitoring

**Scenario:**
1. Ensure metrics-server is running
2. Create a deployment `load-test` with 2 replicas of `nginx`
3. View CPU and memory usage of the pods
4. View node resource usage

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- `minikube addons enable metrics-server`
- `k top pods`
- `k top nodes`

</details>

<details>
<summary>Solution</summary>

```bash
# Enable metrics (if not done)
minikube addons enable metrics-server

# Wait a minute for metrics to be collected

# Create deployment
k create deploy load-test --image=nginx --replicas=2

# View pod metrics
k top pods

# View with containers
k top pods --containers

# View node metrics  
k top nodes

# Sort by memory
k top pods --sort-by=memory
```

</details>

---

## Exercise 3.6: Exec and Copy

**Scenario:**
1. Create pod `exec-test` with image `nginx`
2. Exec into it and create file `/tmp/hello.txt` with content "Hello from pod"
3. Copy that file to your local machine
4. Modify it locally and copy it back

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- `k exec -it exec-test -- /bin/sh`
- `k cp exec-test:/tmp/hello.txt ./hello.txt`
- `k cp ./hello.txt exec-test:/tmp/hello.txt`

</details>

<details>
<summary>Solution</summary>

```bash
# Create pod
k run exec-test --image=nginx

# Exec and create file
k exec -it exec-test -- /bin/sh -c 'echo "Hello from pod" > /tmp/hello.txt'

# Copy to local
k cp exec-test:/tmp/hello.txt ./hello.txt

# View it
cat ./hello.txt

# Modify and copy back
echo "Modified locally" >> ./hello.txt
k cp ./hello.txt exec-test:/tmp/hello.txt

# Verify
k exec exec-test -- cat /tmp/hello.txt
```

</details>

---

## Exercise 3.7: Debug with Ephemeral Container

**Scenario:**
1. Create a pod `minimal` using image `nginx:alpine` (no shell tools)
2. Use an ephemeral debug container to troubleshoot it

**Time target:** 3 minutes

<details>
<summary>Hints</summary>

- `k debug minimal -it --image=busybox`

</details>

<details>
<summary>Solution</summary>

```bash
# Create minimal pod
k run minimal --image=nginx:alpine

# Debug with ephemeral container
k debug minimal -it --image=busybox --target=minimal

# Inside the debug container, you can:
# - Access the same network namespace
# - Inspect processes
# - Run diagnostic tools
```

</details>
