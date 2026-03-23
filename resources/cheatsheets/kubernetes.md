# Kubernetes (K8s) Cheatsheet

Comprehensive reference for Kubernetes container orchestration platform.

---

## Installation

### kubectl
```bash
# Linux
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Verify
kubectl version --client

# Enable bash completion
echo 'source <(kubectl completion bash)' >>~/.bashrc
echo 'alias k=kubectl' >>~/.bashrc
echo 'complete -F __start_kubectl k' >>~/.bashrc
```

### Minikube (Local Cluster)
```bash
# Install
curl -LO https://storage.googleapis.com/minikube/releases/latest/minikube-linux-amd64
sudo install minikube-linux-amd64 /usr/local/bin/minikube

# Start cluster
minikube start

# Stop cluster
minikube stop

# Delete cluster
minikube delete

# Access dashboard
minikube dashboard
```

---

## kubectl Basics

### Configuration
```bash
# View config
kubectl config view

# Show current context
kubectl config current-context

# List contexts
kubectl config get-contexts

# Switch context
kubectl config use-context context-name

# Set namespace for context
kubectl config set-context --current --namespace=my-namespace
```

### General Commands
```bash
# Get cluster info
kubectl cluster-info

# Get nodes
kubectl get nodes

# Describe node
kubectl describe node node-name

# Get API resources
kubectl api-resources

# Explain resource
kubectl explain pod
kubectl explain pod.spec.containers
```

---

## Pods

### Managing Pods
```bash
# List pods
kubectl get pods
kubectl get pods -A                    # All namespaces
kubectl get pods -n namespace          # Specific namespace
kubectl get pods -o wide               # More details
kubectl get pods --show-labels         # Show labels
kubectl get pods -w                    # Watch for changes

# Create pod from YAML
kubectl apply -f pod.yaml

# Create pod from command
kubectl run nginx --image=nginx

# Describe pod
kubectl describe pod pod-name

# Delete pod
kubectl delete pod pod-name

# Delete all pods in namespace
kubectl delete pods --all

# Force delete pod
kubectl delete pod pod-name --force --grace-period=0
```

### Pod YAML Example
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: nginx-pod
  namespace: default
  labels:
    app: nginx
    tier: frontend
  annotations:
    description: "Nginx web server"
spec:
  containers:
  - name: nginx
    image: nginx:1.21
    ports:
    - containerPort: 80
      protocol: TCP
    env:
    - name: ENVIRONMENT
      value: "production"
    resources:
      requests:
        memory: "64Mi"
        cpu: "250m"
      limits:
        memory: "128Mi"
        cpu: "500m"
    livenessProbe:
      httpGet:
        path: /healthz
        port: 80
      initialDelaySeconds: 3
      periodSeconds: 10
    readinessProbe:
      httpGet:
        path: /ready
        port: 80
      initialDelaySeconds: 5
      periodSeconds: 5
  restartPolicy: Always
```

### Interacting with Pods
```bash
# Execute command in pod
kubectl exec pod-name -- ls /

# Interactive shell
kubectl exec -it pod-name -- bash

# Execute in specific container (multi-container pod)
kubectl exec -it pod-name -c container-name -- bash

# View logs
kubectl logs pod-name
kubectl logs pod-name -f                    # Follow
kubectl logs pod-name --tail=100            # Last 100 lines
kubectl logs pod-name -c container-name     # Specific container
kubectl logs pod-name --previous            # Previous instance

# Copy files
kubectl cp pod-name:/path/to/file /local/path
kubectl cp /local/path pod-name:/path/to/file

# Port forward
kubectl port-forward pod-name 8080:80

# Get pod metrics
kubectl top pod pod-name
```

---

## Deployments

### Managing Deployments
```bash
# Create deployment
kubectl create deployment nginx --image=nginx

# Create from YAML
kubectl apply -f deployment.yaml

# List deployments
kubectl get deployments
kubectl get deploy -o wide

# Describe deployment
kubectl describe deployment deployment-name

# Scale deployment
kubectl scale deployment deployment-name --replicas=5

# Autoscale
kubectl autoscale deployment deployment-name --min=2 --max=10 --cpu-percent=80

# Update image
kubectl set image deployment/deployment-name container-name=nginx:1.22

# Rollout status
kubectl rollout status deployment/deployment-name

# Rollout history
kubectl rollout history deployment/deployment-name

# Rollback
kubectl rollout undo deployment/deployment-name
kubectl rollout undo deployment/deployment-name --to-revision=2

# Pause/resume rollout
kubectl rollout pause deployment/deployment-name
kubectl rollout resume deployment/deployment-name

# Delete deployment
kubectl delete deployment deployment-name
```

### Deployment YAML Example
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: nginx-deployment
  labels:
    app: nginx
spec:
  replicas: 3
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxSurge: 1
      maxUnavailable: 1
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
        image: nginx:1.21
        ports:
        - containerPort: 80
        resources:
          requests:
            memory: "64Mi"
            cpu: "250m"
          limits:
            memory: "128Mi"
            cpu: "500m"
        livenessProbe:
          httpGet:
            path: /
            port: 80
          initialDelaySeconds: 30
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /
            port: 80
          initialDelaySeconds: 5
          periodSeconds: 5
```

---

## Services

### Managing Services
```bash
# List services
kubectl get services
kubectl get svc

# Describe service
kubectl describe service service-name

# Expose deployment as service
kubectl expose deployment deployment-name --port=80 --target-port=8080

# Create ClusterIP service
kubectl create service clusterip my-service --tcp=80:8080

# Delete service
kubectl delete service service-name
```

### Service Types

#### ClusterIP (Internal only)
```yaml
apiVersion: v1
kind: Service
metadata:
  name: my-service
spec:
  type: ClusterIP
  selector:
    app: nginx
  ports:
  - port: 80
    targetPort: 8080
    protocol: TCP
```

#### NodePort (External access via node IP)
```yaml
apiVersion: v1
kind: Service
metadata:
  name: my-service
spec:
  type: NodePort
  selector:
    app: nginx
  ports:
  - port: 80
    targetPort: 8080
    nodePort: 30000  # Range: 30000-32767
    protocol: TCP
```

#### LoadBalancer (Cloud load balancer)
```yaml
apiVersion: v1
kind: Service
metadata:
  name: my-service
spec:
  type: LoadBalancer
  selector:
    app: nginx
  ports:
  - port: 80
    targetPort: 8080
    protocol: TCP
```

#### Headless Service
```yaml
apiVersion: v1
kind: Service
metadata:
  name: my-headless-service
spec:
  clusterIP: None  # Headless
  selector:
    app: nginx
  ports:
  - port: 80
    targetPort: 8080
```

---

## ConfigMaps and Secrets

### ConfigMaps
```bash
# Create from literal
kubectl create configmap my-config --from-literal=key1=value1

# Create from file
kubectl create configmap my-config --from-file=config.txt

# Create from directory
kubectl create configmap my-config --from-file=./configs/

# Create from YAML
kubectl apply -f configmap.yaml

# List ConfigMaps
kubectl get configmaps
kubectl get cm

# Describe
kubectl describe configmap my-config

# View content
kubectl get configmap my-config -o yaml

# Delete
kubectl delete configmap my-config
```

#### ConfigMap YAML
```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: app-config
data:
  database_url: "postgresql://localhost:5432/mydb"
  log_level: "info"
  config.json: |
    {
      "environment": "production",
      "debug": false
    }
```

#### Using ConfigMap in Pod
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: myapp
spec:
  containers:
  - name: app
    image: myapp:latest
    envFrom:
    - configMapRef:
        name: app-config
    # Or specific keys:
    env:
    - name: DATABASE_URL
      valueFrom:
        configMapKeyRef:
          name: app-config
          key: database_url
    # Or as volume:
    volumeMounts:
    - name: config-volume
      mountPath: /etc/config
  volumes:
  - name: config-volume
    configMap:
      name: app-config
```

### Secrets
```bash
# Create from literal
kubectl create secret generic my-secret --from-literal=password=secret123

# Create from file
kubectl create secret generic my-secret --from-file=ssh-key=~/.ssh/id_rsa

# Create TLS secret
kubectl create secret tls tls-secret --cert=path/to/cert --key=path/to/key

# Create docker registry secret
kubectl create secret docker-registry regcred \
  --docker-server=registry.example.com \
  --docker-username=user \
  --docker-password=pass \
  --docker-email=email@example.com

# List secrets
kubectl get secrets

# Describe (doesn't show values)
kubectl describe secret my-secret

# View content (base64 encoded)
kubectl get secret my-secret -o yaml

# Decode secret
kubectl get secret my-secret -o jsonpath='{.data.password}' | base64 -d

# Delete
kubectl delete secret my-secret
```

#### Secret YAML
```yaml
apiVersion: v1
kind: Secret
metadata:
  name: app-secret
type: Opaque
data:
  username: YWRtaW4=        # base64 encoded
  password: cGFzc3dvcmQ=    # base64 encoded
# Or use stringData (automatically encoded):
stringData:
  api-key: "my-api-key-123"
```

---

## Namespaces

```bash
# List namespaces
kubectl get namespaces
kubectl get ns

# Create namespace
kubectl create namespace dev

# Delete namespace (deletes all resources in it!)
kubectl delete namespace dev

# Set default namespace for context
kubectl config set-context --current --namespace=dev

# Run command in specific namespace
kubectl get pods -n dev

# Run command in all namespaces
kubectl get pods -A
kubectl get pods --all-namespaces
```

### Namespace YAML
```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: development
  labels:
    env: dev
```

---

## Labels and Selectors

```bash
# Show labels
kubectl get pods --show-labels

# Add label
kubectl label pod pod-name env=production

# Update label
kubectl label pod pod-name env=staging --overwrite

# Remove label
kubectl label pod pod-name env-

# Select by label
kubectl get pods -l env=production
kubectl get pods -l 'env in (production,staging)'
kubectl get pods -l 'env,app=nginx'
kubectl get pods -l '!env'

# Label nodes
kubectl label nodes node-name disktype=ssd

# Select node with labels (in pod spec)
nodeSelector:
  disktype: ssd
```

---

## Volumes

### PersistentVolume (PV)
```yaml
apiVersion: v1
kind: PersistentVolume
metadata:
  name: my-pv
spec:
  capacity:
    storage: 10Gi
  accessModes:
    - ReadWriteOnce
  persistentVolumeReclaimPolicy: Retain
  storageClassName: standard
  hostPath:
    path: /mnt/data
```

### PersistentVolumeClaim (PVC)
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
      storage: 5Gi
  storageClassName: standard
```

### Using PVC in Pod
```yaml
apiVersion: v1
kind: Pod
metadata:
  name: myapp
spec:
  containers:
  - name: app
    image: nginx
    volumeMounts:
    - name: data
      mountPath: /data
  volumes:
  - name: data
    persistentVolumeClaim:
      claimName: my-pvc
```

### Volume Types
```yaml
# EmptyDir (temporary)
volumes:
- name: cache
  emptyDir: {}

# HostPath (node filesystem)
volumes:
- name: host-data
  hostPath:
    path: /data
    type: Directory

# ConfigMap
volumes:
- name: config
  configMap:
    name: app-config

# Secret
volumes:
- name: secret
  secret:
    secretName: app-secret

# NFS
volumes:
- name: nfs
  nfs:
    server: nfs-server.example.com
    path: /path/to/share
```

---

## Ingress

### Ingress YAML
```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: my-ingress
  annotations:
    nginx.ingress.kubernetes.io/rewrite-target: /
    cert-manager.io/cluster-issuer: letsencrypt-prod
spec:
  ingressClassName: nginx
  tls:
  - hosts:
    - example.com
    secretName: tls-secret
  rules:
  - host: example.com
    http:
      paths:
      - path: /app
        pathType: Prefix
        backend:
          service:
            name: app-service
            port:
              number: 80
      - path: /api
        pathType: Prefix
        backend:
          service:
            name: api-service
            port:
              number: 3000
```

### Ingress Commands
```bash
# List ingresses
kubectl get ingress
kubectl get ing

# Describe ingress
kubectl describe ingress my-ingress

# Install NGINX Ingress Controller
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.8.1/deploy/static/provider/cloud/deploy.yaml
```

---

## Resource Management

### Resource Requests and Limits
```yaml
resources:
  requests:        # Minimum guaranteed
    memory: "64Mi"
    cpu: "250m"
  limits:          # Maximum allowed
    memory: "128Mi"
    cpu: "500m"
```

### Resource Quotas
```yaml
apiVersion: v1
kind: ResourceQuota
metadata:
  name: compute-quota
  namespace: dev
spec:
  hard:
    requests.cpu: "10"
    requests.memory: 10Gi
    limits.cpu: "20"
    limits.memory: 20Gi
    persistentvolumeclaims: "10"
    pods: "50"
```

### Limit Ranges
```yaml
apiVersion: v1
kind: LimitRange
metadata:
  name: limits
  namespace: dev
spec:
  limits:
  - max:
      cpu: "2"
      memory: 2Gi
    min:
      cpu: "100m"
      memory: 64Mi
    default:
      cpu: "500m"
      memory: 256Mi
    defaultRequest:
      cpu: "250m"
      memory: 128Mi
    type: Container
```

---

## StatefulSets

### StatefulSet YAML
```yaml
apiVersion: apps/v1
kind: StatefulSet
metadata:
  name: web
spec:
  serviceName: "web"
  replicas: 3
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
        image: nginx:1.21
        ports:
        - containerPort: 80
        volumeMounts:
        - name: www
          mountPath: /usr/share/nginx/html
  volumeClaimTemplates:
  - metadata:
      name: www
    spec:
      accessModes: [ "ReadWriteOnce" ]
      resources:
        requests:
          storage: 1Gi
```

---

## DaemonSets

### DaemonSet YAML
```yaml
apiVersion: apps/v1
kind: DaemonSet
metadata:
  name: logging-agent
spec:
  selector:
    matchLabels:
      app: logging-agent
  template:
    metadata:
      labels:
        app: logging-agent
    spec:
      containers:
      - name: fluentd
        image: fluent/fluentd:v1.14
        volumeMounts:
        - name: varlog
          mountPath: /var/log
      volumes:
      - name: varlog
        hostPath:
          path: /var/log
```

---

## Jobs and CronJobs

### Job YAML
```yaml
apiVersion: batch/v1
kind: Job
metadata:
  name: backup-job
spec:
  template:
    spec:
      containers:
      - name: backup
        image: backup:latest
        command: ["./backup.sh"]
      restartPolicy: OnFailure
  backoffLimit: 4
  completions: 1
  parallelism: 1
```

### CronJob YAML
```yaml
apiVersion: batch/v1
kind: CronJob
metadata:
  name: daily-backup
spec:
  schedule: "0 2 * * *"  # 2 AM daily
  jobTemplate:
    spec:
      template:
        spec:
          containers:
          - name: backup
            image: backup:latest
            command: ["./backup.sh"]
          restartPolicy: OnFailure
  successfulJobsHistoryLimit: 3
  failedJobsHistoryLimit: 1
```

---

## RBAC (Role-Based Access Control)

### ServiceAccount
```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: my-service-account
  namespace: default
```

### Role and RoleBinding (namespace-scoped)
```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: pod-reader
  namespace: default
rules:
- apiGroups: [""]
  resources: ["pods"]
  verbs: ["get", "watch", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: read-pods
  namespace: default
subjects:
- kind: ServiceAccount
  name: my-service-account
  namespace: default
roleRef:
  kind: Role
  name: pod-reader
  apiGroup: rbac.authorization.k8s.io
```

### ClusterRole and ClusterRoleBinding (cluster-wide)
```yaml
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: node-reader
rules:
- apiGroups: [""]
  resources: ["nodes"]
  verbs: ["get", "watch", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: read-nodes
subjects:
- kind: ServiceAccount
  name: my-service-account
  namespace: default
roleRef:
  kind: ClusterRole
  name: node-reader
  apiGroup: rbac.authorization.k8s.io
```

---

## Troubleshooting

### Common Commands
```bash
# Check pod status
kubectl get pods
kubectl describe pod pod-name

# Check pod logs
kubectl logs pod-name
kubectl logs pod-name --previous  # Previous crashed container

# Check events
kubectl get events
kubectl get events --sort-by='.metadata.creationTimestamp'

# Check node status
kubectl get nodes
kubectl describe node node-name
kubectl top nodes

# Check resource usage
kubectl top pods
kubectl top nodes

# Debug pod issues
kubectl exec -it pod-name -- bash
kubectl run debug --image=busybox --rm -it --restart=Never -- sh

# Check API server health
kubectl get --raw /healthz
kubectl get componentstatuses

# Check cluster info
kubectl cluster-info
kubectl cluster-info dump
```

### Common Issues
```bash
# ImagePullBackOff / ErrImagePull
kubectl describe pod pod-name  # Check image name, registry access

# CrashLoopBackOff
kubectl logs pod-name           # Check application logs
kubectl logs pod-name --previous  # Previous instance

# Pending (can't schedule)
kubectl describe pod pod-name  # Check resource requests, node selectors
kubectl get nodes              # Check node capacity

# Not Ready
kubectl describe pod pod-name  # Check readiness probe
kubectl logs pod-name          # Check application logs

# Network issues
kubectl exec -it pod-name -- nslookup service-name
kubectl exec -it pod-name -- curl service-name
kubectl get endpoints service-name
```

---

## Helm

### Installation
```bash
# Linux
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Verify
helm version
```

### Helm Commands
```bash
# Add repository
helm repo add stable https://charts.helm.sh/stable
helm repo update

# Search charts
helm search repo nginx

# Install chart
helm install my-release stable/nginx

# Install with custom values
helm install my-release stable/nginx -f values.yaml

# List releases
helm list
helm list -A  # All namespaces

# Upgrade release
helm upgrade my-release stable/nginx

# Rollback release
helm rollback my-release 1

# Uninstall release
helm uninstall my-release

# Show chart values
helm show values stable/nginx

# Get release values
helm get values my-release

# Create chart
helm create mychart

# Package chart
helm package mychart

# Lint chart
helm lint mychart
```

---

## Quick Reference

| Resource | Short | Command Example |
|----------|-------|-----------------|
| pods | po | `kubectl get po` |
| deployments | deploy | `kubectl get deploy` |
| services | svc | `kubectl get svc` |
| replicasets | rs | `kubectl get rs` |
| namespaces | ns | `kubectl get ns` |
| nodes | no | `kubectl get no` |
| configmaps | cm | `kubectl get cm` |
| persistentvolumes | pv | `kubectl get pv` |
| persistentvolumeclaims | pvc | `kubectl get pvc` |
| ingresses | ing | `kubectl get ing` |

---

## Resources

- Official Docs: https://kubernetes.io/docs/
- Kubectl Reference: https://kubernetes.io/docs/reference/kubectl/
- API Reference: https://kubernetes.io/docs/reference/kubernetes-api/
- Kubectl Cheat Sheet: https://kubernetes.io/docs/reference/kubectl/cheatsheet/
- Interactive Tutorial: https://kubernetes.io/docs/tutorials/kubernetes-basics/
