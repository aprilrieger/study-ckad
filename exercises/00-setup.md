# Exercise Setup

## Start Minikube

```bash
# Start with enough resources
minikube start --cpus=2 --memory=4096

# Enable useful addons
minikube addons enable metrics-server
minikube addons enable ingress

# Verify
kubectl get nodes
kubectl get pods -A
```

## Aliases (Use During Practice)

Add to your shell:

```bash
alias k=kubectl
alias kn='kubectl config set-context --current --namespace'
alias kgp='kubectl get pods'
alias kgs='kubectl get svc'
alias kgd='kubectl get deploy'
source <(kubectl completion bash)
complete -F __start_kubectl k
```

## Exercise Format

Each exercise has:
- **Scenario** - What you need to do
- **Hints** - Nudges if stuck
- **Solution** - Full answer

**Try without looking at hints/solutions first.** Time yourself - the exam is time-pressured.

## Cleanup Between Exercises

```bash
# Delete everything in default namespace
k delete all --all

# Or delete specific namespace
k delete ns exercise-ns
```
