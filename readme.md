# Kubernetes Order API Platform

## Business Overview

# Business case 1

* NovaRetail currently manually run their application(customer order api) as a container on a VM. This creates operational problems such as:
  * A crashed container requires manual intervention.
  * Deployments cause downtime.
  * Application configuration is embedded in the container.
  * The application cannot easily scale.
  * There is no standardized health monitoring.
  * Developers need a stable internal endpoint for accessing the application.

## The Solution

* Migrate Customer Order API to kubernetes so as to help address the above problems.

## Architecture

![basic k8s architecture for Nova retail](k8s-order-api/docs/k8s-arch-v1.png)

[Architecture docs progression](k8s-order-api/docs)

## Technologies

- Kubernetes
- kind
- Docker
- FastAPI
- Python

## Kubernetes Resources

- Namespace
- Deployment
- ReplicaSet
- Pods
- ClusterIP Service
- ConfigMap
- Secret

## Delivery:

* Built a containerized API and deployed it to a multi-node Kubernetes environment; managed configuration with ConfigMaps and Secrets; exposed workloads through Kubernetes Services; configured resource requests/limits and health probes; observed Kubernetes reconciliation and self-healing; performed rolling application updates; diagnosed a failed deployment; and restored service using Deployment rollback.

## Application Deployment

![Architecture Diagram](screenshots/deployment.png)

## Service Discovery

![Architecture Diagram](screenshots/service.png)

## Service endpointslices

![Architecture Diagram](screenshots/endpointslices.png)

## Rolling Update Test

![Architecture Diagram](screenshots/rollout-status.png)

## Troubleshooting

![Architecture Diagram](screenshots/troubleshooting.png)

# Business case 2

* Users should access the application through an HTTP endpoint.
* Some application data needs persistent storage.
* The application should automatically scale when demand increases.
* Containers should operate with safer security settings.
* The application should survive common infrastructure failures.
* Workloads should be distributed across worker nodes where possible.

## Architecture

![k8s-app-deploy-flow-arch-v2](k8s-order-api/docs/K8s-app-deploy-flow-arch-v2.png)

## Persistence Volume Consideration

This deployment uses multiple API replicas (`replicas: 2`) together with a `ReadWriteOnce` PVC.

`ReadWriteOnce` storage is generally intended to be mounted read/write by workloads on a single node, so multiple replicas scheduled across different nodes should not rely on the same PVC for shared application data.

For a production Order API, the application should remain stateless and store persistent business data in an external database or shared storage service instead of depending on a single RWO filesystem shared between replicas.

## Metrics server

![Architecture diagra](screenshots/metric-server-and-hpa.png)

## Application scaling with HPA

Implemented Horizontal Pod Autoscaling using CPU utilization, maintaining two baseline replicas while allowing the Order API to scale to six replicas during increased demand.

![screenshots](screenshots/hpa-autoscaling.png)

![Screenshot](screenshots/hpa-pod-provisioning.png)

![Screenshot](screenshots/hpa-top-pods.png)

## Intentional Pods scheduling outcome

### Without Pod Anti-affinity

![pods without scheduling](screenshots/pods-without-scheduling.png)

### With Pod Anti-affinity -

* Introduced Pod distribution preferences across Kubernetes worker nodes and simulated node maintenance using cordon and drain operations to validate workload rescheduling.

![pod anti-affinity](screenshots/pod-anti-affinity.png)

* NB: Change in pod identity is as a result of the fact that we are dealing with stateless workload - in this case deployment workload

### Investigating while pod 'order-api-5896946cb8-4whlf' - still had a 'pending' status

![tainted-node](screenshots/noschedule-tainted-nodes.png)

## Tainted nodes -  to ensure only designated pods are permissible

![tainted node](screenshots/tainted-node.png)

## To improve container runtime safety and compliance - I added security context

![security context](screenshots/security-context.png)

# Business case 3

* Transform the existing Kubernetes Order API into a secure, maintainable, multi-environment platform using Helm, Kustomize, RBAC, NetworkPolicies, Pod Disruption Budgets, TLS, and controlled deployment strategies.

## Architecture

![architecture release 3](k8s-order-api/docs/release-mgmt-security-arch-v3.png)

### Exiting resource and environment

* Existing multi-node kind cluster, Docker, kubectl, Helm, Python/FastAPI

### Business painpoints:

* Configuration drift: Development and production configurations are being maintained manually.
* Deployment inconsistency: Engineers apply multiple YAML manifests individually.
* Excessive permissions: Application identities and developer access have not been explicitly restricted.
* Unrestricted networking: Workloads can potentially communicate with services they do not need.
* Availability risks: Routine maintenance could disrupt too many replicas.
* Release risks: Application changes require a repeatable, controlled deployment process.
* Transport security: External application traffic requires HTTPS.

## Specific implementations:

### Environment management using Kustomize - can help reduce configuration drift and deployment inconsistency

#Staging

![kustomize staging env](screenshots/kustomize-staging.png)

#prod

![kustomize-prod](screenshots/kustomize-prod.png)

### Application packaging with Helm

* Ensuring application deployment is repeatable using versioned releases.

### Helm order-api release status output report

![Helm install output for the order-api chart](screenshots/helm-install-status-output.png)

### Identity and authorization check result - after implementing role, role-binding and sa.

![authorization output](screenshots/authorization-output.png)

### Network restriction check(ingress) via network-policy - tested output

![Network policy test check](/screenshots/network-policy-check.png)

### Pod availability risks handling using PodDisruptionBudget

* To ensure routine maintenance doesn't result to significant downtime or unavailabilty of replica, thereby creating availability issues. I added a PDB resource to ensure that at least there is a minimum available number of pods running during maintenance.

```YAML
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata:
  name: order-api-pdb
  namespace: nova-prod
spec:
  minAvailable: 2
  selector:
    matchLabels:
      app: order-api
```

### Transport security implementation via TLS

* Implemented encrypted communication between external clients and the Ingress controller:
  * created a local certificate
  * added tls property to my ingress config spec

  ```YAML
  apiVersion: networking.k8s.io/v1
  kind: NetworkPolicy
  metadata:
    name: order-api-ingress-policy
    namespace: nova-retail
  spec:
    podSelector:
      matchLabels:
        app: order-api
    policyTypes:
      - Ingress
    
    ingress:
      - from:
          - namespaceSelector:
              matchLabels:
                kubernetes.io/metadata.name: nova-retail
            podSelector:
              matchLabels:
                app.kubernetes.io/name: traefik
        ports:
          - protocol: TCP
            port: 8000
  ```

### Blue-Green deployment architecture 

* Running side-by-side two separate deployments for test purposes

![blue-green-deploy](k8s-order-api/docs/blue-green-deploy.png)

- BG Deployment status

![BG-deploy-status](screenshots/blue-gree-deploy-status.png)

### Summary:

- Built and progressively hardened a multi-node Kubernetes application platform, implementing environment-specific configuration with Kustomize, Helm-based release management, least-privilege RBAC, NetworkPolicy-based traffic isolation, Pod Disruption Budgets, TLS termination, controlled deployment strategies


# Business case 4

- Gitops, CI-CD automation and Observability

### Objective:

- To evolve NovaRetail from a manually operated Kubernetes application into a platform with repeatable delivery, auditable configuration and measurable operational health.

### Architecture:

![GitOps](k8s-order-api/docs/Gitops-arch-v4.png)

### Engineering requirements

| ID     | Business requirement               | Technical solution                         |
| ------ | ---------------------------------- | ------------------------------------------ |
| REQ-01 | Automated application testing      | GitHub Actions and pytest                  |
| REQ-02 | Centralized image distribution     | GHCR                                       |
| REQ-03 | Container vulnerability assessment | Trivy                                      |
| REQ-04 | Automated Kubernetes deployment    | Argo CD                                    |
| REQ-05 | Configuration drift detection      | GitOps reconciliation                      |
| REQ-06 | Controlled environment promotion   | Kustomize overlays and pull requests       |
| REQ-07 | Infrastructure monitoring          | Prometheus                                 |
| REQ-08 | Application monitoring             | Prometheus instrumentation                 |
| REQ-09 | Operational dashboards             | Grafana                                    |
| REQ-10 | Automated incident detection       | Prometheus alerting rules and Alertmanager |
| REQ-11 | Automated deployment validation    | Smoke tests                                |
| REQ-12 | Auditable rollback                 | Git revert and Argo CD                     |


### Automated kubernetes deployment with Argo-CD

GitOps introduces the following operating model:

| Traditional deployment               | GitOps deployment                         |
| ------------------------------------ | ----------------------------------------- |
| Engineer executes kubectl            | Engineer commits desired state to Git     |
| Cluster configuration may drift      | Controller detects configuration drift    |
| CI may require cluster credentials   | Argo CD operates inside the cluster       |
| Deployment history may be fragmented | Git provides an auditable change history  |
| Manual recovery                      | Automated reconciliation where configured |

### Argo-CD version info:

* Chart version - argo-cd-10.20.9
* APP version - v3.6.6

### All Deployments are live

![ArgoCD live deployments](screenshots/argo-cd-ui.png)
