# k8s-exercise

Lightweight Kubernetes proof of concept for a three-node Elasticsearch cluster.

The chart in `charts/elasticsearch` uses Elastic's official ECK Helm chart as a
dependency, then creates a minimal `Elasticsearch` custom resource. It avoids
extras such as Kibana, Beats, Logstash, custom dashboards, and bespoke
StatefulSets so the setup stays small and easy to inspect.

## Prerequisites

- Kubernetes cluster with a dynamic volume provisioner
- GKE is the expected Kubernetes target
- Helm 3
- `kubectl`
- DNS for `es.hento.one` points to the cluster's public external address
- An Ingress controller with class `nginx` for cert-manager HTTP-01 challenges

## Install

Use at least three Kubernetes nodes that are dedicated to Elasticsearch. If you
also want a non-dedicated node pool for the ECK operator, cert-manager, and
other system workloads, create a separate general-purpose node pool.

Label and taint three Elasticsearch nodes or the Elasticsearch node pool:

```sh
kubectl label node <es-node-1> dedicated=elasticsearch
kubectl label node <es-node-2> dedicated=elasticsearch
kubectl label node <es-node-3> dedicated=elasticsearch

kubectl taint node <es-node-1> dedicated=elasticsearch:NoSchedule
kubectl taint node <es-node-2> dedicated=elasticsearch:NoSchedule
kubectl taint node <es-node-3> dedicated=elasticsearch:NoSchedule
```

```sh
helm dependency build charts/elasticsearch
helm upgrade --install elasticsearch-poc charts/elasticsearch
```

Wait until the cluster is ready:

```sh
kubectl wait --for=condition=Ready elasticsearch/elasticsearch-poc-elasticsearch-poc --timeout=10m
```

Get the generated `elastic` password:

```sh
PASSWORD="$(kubectl get secret elasticsearch-poc-elasticsearch-poc-es-elastic-user -o go-template='{{.data.elastic | base64decode}}')"
```

Get the external HTTPS endpoint:

```sh
kubectl get service elasticsearch-poc-elasticsearch-poc-es-http
```

Test from the terminal where you set `PASSWORD`, replacing `<external-ip>` with
the service external IP or hostname:

```sh
curl -u "elastic:${PASSWORD}" https://es.hento.one:9200
```

## Lightweight Defaults

- 3 Elasticsearch pods
- 512 MiB JVM heap per pod
- 768 MiB memory request and limit per pod
- 250m CPU request and 500m CPU limit per pod
- 1 GiB persistent volume per pod
- Default `elasticsearch-retain` StorageClass with `Retain` reclaim policy
- GKE Persistent Disk CSI provisioner with SSD-backed `pd-ssd` disks
- HTTPS enabled with ECK-managed certificates
- Elasticsearch HTTPS API exposed with a `LoadBalancer` service on port 9200
- Public certificate for `es.hento.one` issued and renewed by cert-manager
- ECK-managed `elastic` user password stored in a Kubernetes Secret
- Elasticsearch pods require `dedicated=elasticsearch` nodes
- Hard pod anti-affinity keeps Elasticsearch pods on separate Kubernetes nodes

## Credentials

This chart does not store Elasticsearch credentials in Helm values or rendered
manifests. ECK generates the `elastic` user password and stores it in a
Kubernetes Secret named:

```text
elasticsearch-poc-elasticsearch-poc-es-elastic-user
```

Treat this Secret as sensitive. Do not commit decoded passwords, put them in
values files, or pass them through Helm overrides. For local testing, read the
password from Kubernetes when needed and keep the HTTP CA certificate in a
temporary file.

## Certificates

The chart installs cert-manager and creates a cert-manager `Certificate` for
`es.hento.one`. cert-manager stores the issued TLS certificate in this Secret:

```text
elasticsearch-poc-http-tls
```

ECK uses that Secret for the Elasticsearch HTTPS API, so clients see the
cert-manager-managed certificate instead of an ECK self-signed certificate.

The default issuer uses Let's Encrypt HTTP-01 with the `nginx` Ingress class.
For issuance and renewal to work, `es.hento.one` must resolve to an address that
can reach the cluster's ingress controller on ports 80 and 443.

## Configuration

Adjust the local POC defaults in `charts/elasticsearch/values.yaml`.

The chart creates a default StorageClass named `elasticsearch-retain` and uses
it for Elasticsearch PVCs. It keeps PV data if a PVC is deleted:

```yaml
storageClass:
  enabled: true
  name: elasticsearch-retain
  default: true
  provisioner: pd.csi.storage.gke.io
  parameters:
    type: pd-ssd
```

GKE supports Persistent Disk types such as `pd-balanced`, `pd-ssd`,
`pd-standard`, and `pd-extreme`. AWS `io2` is not a valid GKE disk type; use
`pd-ssd` for this lightweight Elasticsearch POC unless you specifically need
GKE Hyperdisk or `pd-extreme` tuning. Kubernetes does not automatically unset an
existing default StorageClass, so remove the default annotation from any old
class if your cluster already has one.

Common overrides:

```sh
helm upgrade --install elasticsearch-poc charts/elasticsearch \
  --set elasticsearch.storage.size=2Gi \
  --set storageClass.parameters.type=pd-balanced
```

If your dedicated-node label or taint uses different values, override:

```sh
helm upgrade --install elasticsearch-poc charts/elasticsearch \
  --set elasticsearch.scheduling.dedicatedNodeLabel.key=dedicated \
  --set elasticsearch.scheduling.dedicatedNodeLabel.value=elasticsearch \
  --set elasticsearch.scheduling.dedicatedNodeTaint.key=dedicated \
  --set elasticsearch.scheduling.dedicatedNodeTaint.value=elasticsearch
```
