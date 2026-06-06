# CKAD Quick Reference Cheatsheet

Print this or keep it open during practice.

## Exam Setup (Do This First!)

```bash
alias k=kubectl
alias kn='kubectl config set-context --current --namespace'
source <(kubectl completion bash)
complete -F __start_kubectl k
export KUBE_EDITOR=vim
```

## Generate YAML Fast

```bash
k run pod-name --image=img --dry-run=client -o yaml > pod.yaml
k create deploy name --image=img --dry-run=client -o yaml > deploy.yaml
k create svc clusterip name --tcp=80:80 --dry-run=client -o yaml
k create job name --image=img --dry-run=client -o yaml
k create cronjob name --image=img --schedule="* * * * *" --dry-run=client -o yaml
```

## Pods

```bash
k run nginx --image=nginx
k run nginx --image=nginx --port=80 --env=VAR=value
k run busybox --image=busybox --rm -it --restart=Never -- sh
k delete pod nginx --grace-period=0 --force
```

## Deployments

```bash
k create deploy nginx --image=nginx --replicas=3
k scale deploy nginx --replicas=5
k set image deploy/nginx nginx=nginx:1.20
k rollout status deploy/nginx
k rollout history deploy/nginx
k rollout undo deploy/nginx
k rollout undo deploy/nginx --to-revision=1
```

## Services

```bash
k expose pod nginx --port=80
k expose deploy nginx --port=80 --type=NodePort
k expose deploy nginx --port=8080 --target-port=80
k create svc clusterip nginx --tcp=80:80
```

## ConfigMaps

```bash
k create cm name --from-literal=key=value
k create cm name --from-file=file.txt
k create cm name --from-env-file=.env
```

## Secrets

```bash
k create secret generic name --from-literal=pass=secret
k create secret tls name --cert=tls.crt --key=tls.key
k create secret docker-registry name --docker-server=x --docker-username=x --docker-password=x
```

## Jobs & CronJobs

```bash
k create job name --image=busybox -- echo hello
k create cronjob name --image=busybox --schedule="*/5 * * * *" -- date
```

## ServiceAccounts

```bash
k create sa name
```

## Ingress

```bash
k create ingress name --rule="host/path=svc:port"
```

## Logs & Debug

```bash
k logs pod
k logs pod -c container
k logs pod --previous
k logs -f pod
k logs -l app=nginx

k exec -it pod -- sh
k exec -it pod -c container -- sh

k describe pod name
k get events --sort-by=.metadata.creationTimestamp

k top pods
k top nodes

k debug pod -it --image=busybox
k cp pod:/path ./local
```

## Quick YAML Patterns

### Pod with Resources
```yaml
resources:
  requests:
    cpu: 100m
    memory: 128Mi
  limits:
    cpu: 200m
    memory: 256Mi
```

### Probes
```yaml
livenessProbe:
  httpGet:
    path: /health
    port: 8080
  initialDelaySeconds: 10
  periodSeconds: 5
```

### ConfigMap as Env
```yaml
envFrom:
- configMapRef:
    name: my-config
```

### Secret as Volume
```yaml
volumes:
- name: secret-vol
  secret:
    secretName: my-secret
containers:
- volumeMounts:
  - name: secret-vol
    mountPath: /etc/secrets
    readOnly: true
```

### SecurityContext
```yaml
securityContext:
  runAsUser: 1000
  runAsNonRoot: true
  allowPrivilegeEscalation: false
  readOnlyRootFilesystem: true
```

### Network Policy Deny All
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

## Cron Schedule

```
┌───────────── minute (0-59)
│ ┌───────────── hour (0-23)
│ │ ┌───────────── day of month (1-31)
│ │ │ ┌───────────── month (1-12)
│ │ │ │ ┌───────────── day of week (0-6, Sun=0)
│ │ │ │ │
* * * * *
```

Examples:
- `*/5 * * * *` - every 5 minutes
- `0 * * * *` - every hour
- `0 0 * * *` - daily at midnight
- `0 0 * * 0` - weekly on Sunday

## DNS Names

```
<service>.<namespace>.svc.cluster.local
```

## Useful Explain

```bash
k explain pod.spec.containers.resources
k explain deployment.spec.strategy
k explain ingress.spec.rules
```
