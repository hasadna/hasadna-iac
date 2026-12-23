# Move Canal and Ceph traffic to the Kamatera LAN

Only sync the `rke2-canal` HelmChartConfig in the **cluster-admin** Argo CD app.
Allow downtime. Keep an operator on the direct API and SSH jump host throughout.
The commands below are for a scheduled window, after review and merge.

## Why this is sufficient

* [rke2.tf](../modules/hasadna/rke2.tf) already attaches WAN then
  `lan-82145-hasadna`. RKE2 v1.33.1+rke2r1 uses private node IPs, a private API
  advertise address and supervisor, and public ExternalIPs. Keep public ingress,
  SSH access, egress, default routes and API certificates intact. Editing install
  triggers could restart every node. There is no Terraform apply.
* Live on 2026-12-23, all seven Flannel logs selected the default route on eth0.
  No Flannel interface argument or external address override was set. Canal's
  interface and regex were empty. Calico uses first-found with networking backend
  none. It does not choose the VXLAN endpoint. Set [Canal flannel.iface](https://docs.rke2.io/networking/basic_network_options)
  to eth1 in hasadna-k8s. Keep VXLAN, masquerade, policy, egressGateway and CIDRs.
* Rook uses the pod network. No host provider, Multus attachments or Ceph network
  CIDRs. Both OSD address sets were pod IPs (10.42.4.234 and 10.42.7.31, client
  ports 6800–6801 and cluster ports 6802–6803). MONs advertise 10.43.x Service IPs.
  Host-network CSI clients also reach remote OSDs via flannel.1. Same-host pod
  routes use cali devices. Leave Rook, Ceph listeners, local disks and external
  backup destinations alone. No separate storage fabric is needed.

| Node | eth1 /23 | Pod subnet | NIC MTU | Important dependencies at inspection |
|---|---|---|---:|---|
| controlplane1 | 172.16.0.17 | 10.42.0.0/24 | 1500 | sole etcd leader, API, DNS |
| worker1 | 172.16.0.18 | 10.42.1.0/24 | 1500 | Vault, Terraform state, monitoring, Rook operator |
| worker2 | 172.16.0.19 | 10.42.2.0/24 | 1500 | local PVs, ingress |
| worker3 | 172.16.0.20 | 10.42.3.0/24 | 9000 | ingress, RGW |
| worker4 | 172.16.0.1 | 10.42.5.0/24 | 9000 | Argo CD, both MDS, toolbox, RGW, databases |
| critical1 | 172.16.0.21 | 10.42.4.0/24 | 1500 | OSD 0, MON p+t, both managers, DNS |
| critical2 | 172.16.0.24 | 10.42.7.0/24 | 1500 | OSD 1, MON s |

Physical MTUs vary. [Flannel v0.26.7](https://github.com/flannel-io/flannel/blob/v0.26.7/pkg/backend/vxlan/device.go)
subtracts 50 from backend MTU 1500 to match the existing 1450 pod veths. The
two jumbo hosts currently have 8950-byte tunnels. Verify new nodes before joining.

## Before the window

Use Bash with kubectl, jq and Argo CD. Use a direct operator kubeconfig with
appropriate rights for the window. Keep the old Git revision and these rollback
files off-cluster. Check that cluster-admin still has manual sync. Verify
both saved files before proceeding.

```bash
set -o pipefail
kubectl config current-context
kubectl get nodes -o wide
kubectl get pdb -A
kubectl -n argocd get app cluster-admin -o json | jq '.spec.syncPolicy,.status.sync.revision'
kubectl -n rook-ceph get pods -o wide
kubectl get etcdsnapshotfiles
rollback_dir=$(mktemp -d)
kubectl -n kube-system get helmchartconfig rke2-canal -o json |
  jq '{spec:{valuesContent:.spec.valuesContent}}' > "$rollback_dir/chart.json"
kubectl -n kube-system get cm rke2-canal-config -o json |
  jq '{data:(.data | {canal_iface,"net-conf.json"})}' > "$rollback_dir/cm.json"

ceph_read() { kubectl --request-timeout=20s -n rook-ceph exec deploy/rook-ceph-toolbox -- ceph "$@"; }
check_health() {
  kubectl get --raw='/readyz?verbose' &&
  kubectl -n kube-system exec etcd-controlplane1 -- etcdctl \
    --cacert=/var/lib/rancher/rke2/server/tls/etcd/server-ca.crt \
    --cert=/var/lib/rancher/rke2/server/tls/etcd/server-client.crt \
    --key=/var/lib/rancher/rke2/server/tls/etcd/server-client.key endpoint status -w table &&
  ceph_read -s && ceph_read health detail
}
check_health
ceph_read osd tree
ceph_read osd dump -f json | jq '.pools[] | [.pool_name,.size,.min_size]'
ceph_read osd ok-to-stop 0
ceph_read osd ok-to-stop 1
```

* Require a healthy sole leader, all nodes Ready, three MONs in quorum, both
  OSDs up/in, all PGs active+clean, functional MDS and no recovery. Investigate
  warnings first. All 345 PGs were clean. MDS_TRIM cleared during inspection,
  TOO_MANY_PGS remained. Resolve or explicitly accept only understood baseline warnings.
* **Neither OSD can safely be stopped.** 29 and 67 PGs respectively would go
  offline. The three default.rgw log/control/meta pools are size 1, the other
  pools size 2/min_size 1. Losing critical1 also loses MON quorum. Do **not**
  drain, reboot, stop storage, bypass PDBs or change replication. Two database
  PDBs on worker4 allow zero disruptions. Only replace Canal pods. A network
  partition can still stall I/O or permit single-copy writes.
* Verify recent [off-node backups](backup.md), restore tests for databases,
  RBD, CephFS, RGW and local PVs, and an [etcd snapshot and matching server
  token](https://docs.rke2.io/datastore/backup_restore). PVC backups alone do
  not cover RGW. Freeze deployments, scheduled jobs and backups, take ingress
  and writers into maintenance, flush databases and verify application writes
  have stopped before sync. If durable recovery or quiescence cannot be assured,
  defer until storage redundancy and MON placement are addressed.
* All 42 directed LAN routes used eth1 with the correct source, DF pings at
  1500 bytes passed and receiver conntrack saw all 42 one-byte UDP 8472 probes.
  No explicit 8472 filter or Calico host policy was found. Recheck host and
  provider ACLs for [peer-only UDP 8472](https://docs.rke2.io/install/requirements),
  and retain the existing peer path for rollback. Never expose VXLAN to the
  Internet. Interface selection alone does not secure the listener. Keep API
  6443, supervisor 9345, kubelet 10250, DNS and etcd access intact.

## Switch one node at a time

The bundled Canal v3.30.0-build2025051500 render changes only the ConfigMap.
The DaemonSet reads its interface via environment at startup. A spontaneous
restart also picks it up, so sync only inside the window. Stop for any other
diff, automatic rollout, Helm failure or unexpected pod replacement.

```bash
argocd app sync cluster-admin --resource helm.cattle.io:HelmChartConfig:kube-system/rke2-canal
kubectl -n kube-system get jobs -l helmcharts.helm.cattle.io/chart=rke2-canal
kubectl -n kube-system get cm rke2-canal-config -o json | jq -e '
  .data.canal_iface=="eth1" and .data.canal_iface_regex=="" and .data.veth_mtu=="1450" and
  (.data["net-conf.json"]|fromjson|.Backend=={"Type":"vxlan","MTU":1500})'
kubectl -n kube-system get pods -l k8s-app=canal -o wide
```

Wait for a new completed Helm job and the expected ConfigMap. Define this
function and run **only the worker2 canary** first. Keep a record of changed nodes.
Flannel may recreate flannel.1. Mixed public/private endpoints can break either
direction via source filtering. Only Calico has a readiness probe.

```bash
replace_canal() {
  local node=$1 pod
  pod=$(kubectl -n kube-system get pods -l k8s-app=canal --field-selector "spec.nodeName=$node" -o name) || return 1
  [[ $pod =~ ^pod/rke2-canal-[a-z0-9]+$ ]] || return 1
  kubectl -n kube-system delete "$pod" --timeout=90s &&
  kubectl -n kube-system rollout status ds/rke2-canal --timeout=120s &&
  kubectl -n kube-system get pods -l k8s-app=canal -o wide
}
replace_canal worker2
```

After **each** replacement wait for a new Ready 2/2 pod, all seven available
and matching Flannel annotation, source device and six peer FDB entries.
Run the following checks. Each FDB destination must match that peer's current
annotation, including mixed peers. Verify bidirectional cross-node traffic
before continuing. Abort on failed checks, new warnings, lost quorum, PG or
OSD changes, I/O errors or stalls. If mixed networking fails, roll back the
canary immediately. Do not push through a partition.

```bash
check_health
kubectl get nodes -o json | jq -r '.items[] | [.metadata.name,
  (.status.addresses[]|select(.type=="InternalIP").address),
  .metadata.annotations["flannel.alpha.coreos.com/public-ip"]] | @tsv'
(
set -e
pods=$(kubectl -n kube-system get pods -l k8s-app=canal -o name)
[[ $(wc -w <<< "$pods") -eq 7 ]] || exit 1
for pod in $pods; do
  echo "$pod"
  kubectl -n kube-system exec "$pod" -c calico-node -- sh -ec '
    ip -d link show flannel.1
    bridge fdb show dev flannel.1
    set -- $(ip -4 route show dev flannel.1 | cut -d" " -f3)
    [ "$#" -eq 6 ] || exit 1
    for peer do
      ping -q -c 1 -W 2 -M do -s 1422 "$peer" || exit 1
    done' || { echo "STOP at $pod"; exit 1; }
done
)
```

Repeat manually with `replace_canal worker3`, then worker1, worker4,
controlplane1, critical2 and finally critical1. Recheck before each critical
host. Never overlap replacements. Keep the direct API available even if Argo
or the toolbox stalls. Leave traffic off until all seven advertise InternalIP,
all tunnels use eth1 MTU 1450 and every FDB points only to private peers.
Check DNS, API, ingress, egress, existing RBD and CephFS mounts and both RGWs
with controlled read/write/read-back tests on disposable data. Resume writers,
jobs and traffic gradually while watching health, latency and errors.

## Rollback

Keep writes paused. Revert the Git change and selectively sync the same resource.
If Git or Argo is unavailable, restore the saved values through the direct API.

```bash
kubectl -n kube-system patch helmchartconfig rke2-canal --type merge --patch-file "$rollback_dir/chart.json"
```

Wait for the original ConfigMap (empty iface, no MTU override). Only if Helm
cannot reconcile during the outage, restore those two fields immediately with
`kubectl -n kube-system patch cm rke2-canal-config --type merge --patch-file "$rollback_dir/cm.json"`.
Use `replace_canal` on affected nodes one by one in reverse order, including any
unplanned restarts. Verify eth0, public FDBs, mixed connectivity and health after
each. Reconcile Git and Helm before reopening. If the API fails, use the jump
host and controlplane1's local kubeconfig. Restore connectivity to the original
MONs and disks first. Do not reset etcd, force quorum or recreate OSDs. Escalate
persistent loss to storage/control-plane recovery with the verified backups.

## Measure the outcome

On 2026-12-23 over ~61 seconds, sender-side surviving UDP 8472 flows between
public node IPs grew by 2.14 GB against 2.57 GB total eth0 TX. Critical peers
exchanged 880 MB of that VXLAN traffic and 870 MB of inner OSD TCP traffic.
These are overlapping counters. They cannot assign every packet or invoice byte.
Repeat under comparable I/O. Check each node twice, a minute apart, using
`kubectl -n kube-system exec POD -c calico-node -- conntrack -L -p udp --dport 8472`.
Compare original-direction bytes by source, destination and source port on the
sender only. Expect increasing private peer bytes and zero growing WAN peer
flows. Verify both OSD routes with `ip route get` in the opposite Canal pod.

Compare 72-hour windows before and after, then a full billing cycle. The
pre-change seven-node totals were about 12.32 TB WAN and 0.87 TB LAN RX+TX.

```promql
sum by (device) (
  increase(node_network_transmit_bytes_total{instance=~"172[.]16[.]0[.](1|17|18|19|20|21|24):9100",device=~"eth0|eth1"}[72h])
+ increase(node_network_receive_bytes_total{instance=~"172[.]16[.]0[.](1|17|18|19|20|21|24):9100",device=~"eth0|eth1"}[72h])
) / 1e12
```

Require a corresponding eth0 decrease and eth1 increase at comparable load.
NIC sums count both ends. Use the provider's billing scope and units for costs.
Compare with the [November audit](https://ticktick.com/webapp/#p/6ad842a8f2a2dc5694f61255/tasks/6af1a1cb97a9f13aa5b691fd)
of 106 TB WAN, 45 TB allowance and $613.91 overage. Target at most 45 TB and
zero overage if the allowance holds. Investigate remaining ingress, external
backups and other servers separately before attributing savings.
