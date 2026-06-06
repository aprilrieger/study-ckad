# Exercises: Application Design & Build

## Exercise 1.1: Multi-Container Pod

**Scenario:**
Create a pod named `web-logger` with two containers:
1. `nginx` container using image `nginx:1.21`
2. `logger` container using image `busybox` that runs: `tail -f /var/log/nginx/access.log`

Both containers should share a volume mounted at `/var/log/nginx` (nginx) and `/logs` (logger).

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- Use `emptyDir` volume type
- Generate base YAML with `k run web-logger --image=nginx:1.21 --dry-run=client -o yaml`
- Add second container and volume mounts manually

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: web-logger
spec:
  containers:
  - name: nginx
    image: nginx:1.21
    volumeMounts:
    - name: logs
      mountPath: /var/log/nginx
  - name: logger
    image: busybox
    command: ["tail", "-f", "/logs/access.log"]
    volumeMounts:
    - name: logs
      mountPath: /logs
  volumes:
  - name: logs
    emptyDir: {}
```

```bash
k apply -f web-logger.yaml
k logs web-logger -c logger
```

</details>

---

## Exercise 1.2: Init Container

**Scenario:**
Create a pod named `app-with-init` that:
1. Has an init container that creates a file `/work-dir/index.html` with content "Hello from init"
2. Has a main `nginx` container that serves this file
3. Uses a shared `emptyDir` volume

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- Init container can use `busybox` with `sh -c 'echo "Hello from init" > /work-dir/index.html'`
- Mount the volume at `/work-dir` in init and `/usr/share/nginx/html` in nginx

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: v1
kind: Pod
metadata:
  name: app-with-init
spec:
  initContainers:
  - name: init
    image: busybox
    command: ['sh', '-c', 'echo "Hello from init" > /work-dir/index.html']
    volumeMounts:
    - name: workdir
      mountPath: /work-dir
  containers:
  - name: nginx
    image: nginx
    volumeMounts:
    - name: workdir
      mountPath: /usr/share/nginx/html
  volumes:
  - name: workdir
    emptyDir: {}
```

Verify:
```bash
k exec app-with-init -- curl localhost
```

</details>

---

## Exercise 1.3: Job with Completions

**Scenario:**
Create a Job named `pi-calc` that:
- Runs the command `perl -Mbignum=bpi -wle 'print bpi(2000)'`
- Completes 3 times total
- Runs 2 pods in parallel
- Has a backoff limit of 4

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- Use `k create job pi-calc --image=perl --dry-run=client -o yaml`
- Add `completions`, `parallelism`, and `backoffLimit` to spec

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: pi-calc
spec:
  completions: 3
  parallelism: 2
  backoffLimit: 4
  template:
    spec:
      restartPolicy: Never
      containers:
      - name: pi
        image: perl
        command: ["perl", "-Mbignum=bpi", "-wle", "print bpi(2000)"]
```

Check progress:
```bash
k get jobs
k get pods -l job-name=pi-calc
```

</details>

---

## Exercise 1.4: CronJob

**Scenario:**
Create a CronJob named `log-time` that:
- Runs every 2 minutes
- Executes `date; echo "Current time logged"`
- Keeps 2 successful job history and 1 failed
- Uses `Forbid` concurrency policy

**Time target:** 4 minutes

<details>
<summary>Hints</summary>

- `k create cronjob log-time --image=busybox --schedule="*/2 * * * *" --dry-run=client -o yaml`
- Add history limits and concurrency policy

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: log-time
spec:
  schedule: "*/2 * * * *"
  concurrencyPolicy: Forbid
  successfulJobsHistoryLimit: 2
  failedJobsHistoryLimit: 1
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: OnFailure
          containers:
          - name: logger
            image: busybox
            command: ["/bin/sh", "-c", "date; echo 'Current time logged'"]
```

Watch it run:
```bash
k get cronjobs
k get jobs --watch
```

</details>

---

## Exercise 1.5: PersistentVolumeClaim

**Scenario:**
1. Create a PVC named `data-pvc` requesting 100Mi with ReadWriteOnce access
2. Create a pod named `data-pod` using image `busybox` that mounts this PVC at `/data`
3. The pod should run `sleep 3600`

**Time target:** 5 minutes

<details>
<summary>Hints</summary>

- Minikube provides default storage class, no need to create PV
- PVC needs `accessModes` and `resources.requests.storage`

</details>

<details>
<summary>Solution</summary>

```yaml
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: data-pvc
spec:
  accessModes:
  - ReadWriteOnce
  resources:
    requests:
      storage: 100Mi
---
apiVersion: v1
kind: Pod
metadata:
  name: data-pod
spec:
  containers:
  - name: app
    image: busybox
    command: ["sleep", "3600"]
    volumeMounts:
    - name: data
      mountPath: /data
  volumes:
  - name: data
    persistentVolumeClaim:
      claimName: data-pvc
```

Verify:
```bash
k get pvc
k exec data-pod -- ls /data
```

</details>
