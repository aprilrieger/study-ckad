#!/usr/bin/env bash
set -euo pipefail

# CKAD local lab setup with Minikube
# Supports macOS and Linux.
# Assumes Docker Desktop/Docker Engine is already installed and running.

echo "== CKAD Minikube Local Lab Setup =="

OS="$(uname -s)"
ARCH="$(uname -m)"

command_exists() {
  command -v "$1" >/dev/null 2>&1
}

echo "Checking Docker..."
if ! command_exists docker; then
  echo "ERROR: Docker is not installed or not on PATH."
  echo "Install Docker Desktop first, then rerun this script."
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  echo "ERROR: Docker is installed but not running."
  echo "Start Docker Desktop/Docker Engine, then rerun this script."
  exit 1
fi

echo "Docker looks good."

echo "Checking kubectl..."
if ! command_exists kubectl; then
  echo "kubectl not found. Installing..."

  if [[ "$OS" == "Darwin" ]]; then
    if ! command_exists brew; then
      echo "ERROR: Homebrew is required on macOS for this script."
      echo "Install Homebrew from https://brew.sh, then rerun this script."
      exit 1
    fi
    brew install kubectl

  elif [[ "$OS" == "Linux" ]]; then
    curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
    sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
    rm -f kubectl

  else
    echo "ERROR: Unsupported OS: $OS"
    exit 1
  fi
else
  echo "kubectl already installed."
fi

echo "Checking Minikube..."
if ! command_exists minikube; then
  echo "Minikube not found. Installing..."

  if [[ "$OS" == "Darwin" ]]; then
    if ! command_exists brew; then
      echo "ERROR: Homebrew is required on macOS for this script."
      echo "Install Homebrew from https://brew.sh, then rerun this script."
      exit 1
    fi
    brew install minikube

  elif [[ "$OS" == "Linux" ]]; then
    curl -LO https://github.com/kubernetes/minikube/releases/latest/download/minikube-linux-amd64
    sudo install minikube-linux-amd64 /usr/local/bin/minikube
    rm -f minikube-linux-amd64

  else
    echo "ERROR: Unsupported OS: $OS"
    exit 1
  fi
else
  echo "Minikube already installed."
fi

echo "Versions:"
docker --version
kubectl version --client=true
minikube version

echo "Starting Minikube..."
minikube start --driver=docker --cpus=2 --memory=4096

echo "Enabling useful CKAD add-ons..."
minikube addons enable ingress
minikube addons enable metrics-server

echo "Checking cluster..."
kubectl get nodes
kubectl get pods -A

echo "Running quick nginx test..."
kubectl run nginx --image=nginx --restart=Never || true
kubectl wait --for=condition=Ready pod/nginx --timeout=90s
kubectl get pod nginx -o wide
kubectl delete pod nginx

echo
echo "SUCCESS: Minikube is ready for CKAD labs."
echo "Try: kubectl run test --image=nginx --dry-run=client -o yaml > pod.yaml"
