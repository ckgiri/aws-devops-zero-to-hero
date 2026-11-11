# Day 27: Kubernetes on AWS With Amazon EKS

| Time | Cost | You need |
| --- | --- | --- |
| 2 hours | Control plane $0.10 per hour, Auto Mode nodes (EC2 plus a management fee), NLB about $0.0225 per hour. About $0.50 for the lab. **Delete the same day** | [eksctl](https://eksctl.io), [kubectl](https://kubernetes.io/docs/tasks/tools/), the Day 25 image |

## What you will build

An EKS cluster in Auto Mode, where AWS runs the nodes, load balancers and storage. You deploy the Day 25 image as a hardened Deployment with probes, resource requests and zone spreading. A Service creates a Network Load Balancer, and a HorizontalPodAutoscaler scales pods on CPU.

```mermaid
flowchart LR
    U[Users] --> NLB[NLB from Service web]
    subgraph EKS[EKS cluster aws30-eks, Auto Mode]
        subgraph NS[namespace aws30, restricted pod security]
            D[Deployment web: 2 to 8 pods]
            H[HPA cpu 60%]
            P[PodDisruptionBudget]
        end
        N[Nodes managed by AWS]
    end
    NLB --> D
    H --> D
    ECR[(ECR aws30-web)] --> D
```

## Why it matters

Kubernetes is the most common container platform in job ads. EKS runs the control plane for you across three zones. Auto Mode goes further and manages nodes, so you can focus on the Kubernetes objects every team uses: Deployments, Services, probes, autoscaling and security contexts.

## Core concepts

| Term | Plain meaning |
| --- | --- |
| Control plane | API server, scheduler and etcd; run by EKS |
| Node | EC2 instance that runs pods; Auto Mode picks types and replaces them |
| Pod | One or more containers sharing a network address |
| Deployment | Keeps N identical pods running and rolls out changes |
| Service | Stable address for a set of pods; type `LoadBalancer` creates an AWS load balancer |
| Readiness and liveness probes | Readiness: send traffic? Liveness: restart the container? |
| Requests and limits | Requests reserve resources for scheduling; limits cap use |
| HPA | Changes replica count from metrics such as CPU (needs metrics-server) |
| Pod Identity | Gives pods IAM roles without node-wide permissions |

## Lab

### Step 1: Create the cluster

```bash
cd day-27-eks
eksctl create cluster -f cluster.yaml
kubectl get nodes        # may be empty: Auto Mode adds nodes when pods need them
```

[cluster.yaml](cluster.yaml) turns on Auto Mode, installs metrics-server and sends control plane logs to CloudWatch for 7 days.

### Step 2: Deploy the app

```bash
TAG=<your Day 25 tag> ./scripts/deploy-app.sh
```

[scripts/deploy-app.sh](scripts/deploy-app.sh) applies [k8s/namespace.yaml](k8s/namespace.yaml) (restricted pod security), [k8s/deployment.yaml](k8s/deployment.yaml), [k8s/service.yaml](k8s/service.yaml) and [k8s/hpa.yaml](k8s/hpa.yaml). Auto Mode starts a node within about a minute. Open the `EXTERNAL-IP` of `service/web` in a browser after 2 to 3 minutes.

### Step 3: Self-healing

```bash
kubectl -n aws30 delete pod -l app=web --wait=false
kubectl -n aws30 get pods -w
```

New pods replace the deleted ones within seconds.

### Step 4: Rolling update and rollback

```bash
kubectl -n aws30 set env deployment/web APP_VERSION=v2 APP_COLOR=#1d8102
kubectl -n aws30 rollout status deployment/web
kubectl -n aws30 rollout history deployment/web
kubectl -n aws30 rollout undo deployment/web
```

### Step 5: Autoscaling

```bash
kubectl -n aws30 run load --image=busybox:1.37 --restart=Never -- \
  /bin/sh -c "while true; do wget -q -O- http://web.aws30 >/dev/null; done"
kubectl -n aws30 get hpa web -w
```

Replicas grow above 2 as CPU passes 60%, and Auto Mode adds nodes if needed. Delete the load pod with `kubectl -n aws30 delete pod load` and watch it scale back after about 5 minutes. The restricted namespace may reject `busybox`; if so, run the load pod in the `default` namespace against `http://web.aws30.svc.cluster.local`.

## Verify

```bash
kubectl -n aws30 get deploy,svc,hpa,pdb
kubectl top pods -n aws30
```

Expected: Deployment `2/2` ready, Service with an external hostname, HPA showing CPU usage, and pod metrics.

## Cleanup

```bash
./day-27-eks/scripts/cleanup.sh
```

The script deletes the namespace first so the NLB is removed, then the cluster. Check the EC2 console for leftover load balancers.

## Troubleshooting

| Symptom | Fix |
| --- | --- |
| Pods `Pending` | Auto Mode is starting a node; wait 1 to 2 minutes, then `kubectl describe pod` |
| `ImagePullBackOff` | Wrong account, tag or Region in the image name |
| `CreateContainerConfigError` with `runAsNonRoot` | Image runs as root; the Day 25 image uses uid 10001 |
| Service `EXTERNAL-IP` stays `<pending>` | `loadBalancerClass` missing or Auto Mode disabled; check `kubectl describe svc web` |
| HPA shows `<unknown>` | metrics-server not ready or pods have no CPU requests |
| `You must be logged in to the server` | Run `aws eks update-kubeconfig --name aws30-eks --region us-east-1` |

## Production notes

- Manage manifests with Helm or Kustomize and deploy through GitOps (Argo CD or Flux).
- Use EKS Pod Identity for AWS access from pods, and network policies to limit pod-to-pod traffic.
- Keep the cluster version current: EKS standard support lasts about 14 months per version.
- Use an ALB Ingress with HTTPS for web apps, and separate clusters or namespaces per environment.

## Interview questions

See [interview.md](interview.md).

## Further reading

- [EKS Auto Mode](https://docs.aws.amazon.com/eks/latest/userguide/automode.html)
- [eksctl config file schema](https://eksctl.io/usage/schema/)
- [Kubernetes probes](https://kubernetes.io/docs/concepts/configuration/liveness-readiness-startup-probes/)

Previous: [Day 26](../day-26-ecs-fargate/README.md) · Next: [Day 28: Secrets Manager, Parameter Store and KMS](../day-28-secrets-and-kms/README.md)
