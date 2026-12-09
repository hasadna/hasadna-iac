locals {
  rke2_storage = {
    # namespace = {
    #   name = {
    #
    #     node: create local storage on this node
    #       if set to "rook" - it will use the Rook Ceph cluster
    #           by default it will allow single pod to use the storage, to share storage with multiple pods, set rook_shared: true
    #           you must set rook_storage_request_gi to specify the requested storage size
    #
    #     path: if set, will use this as the suffix for the storage path, otherwise will use the name
    #     namespace_path: if set, will use this as the prefix for the storage path, otherwise will use the namespace name
    #     full_path: if set, will use this as the full path from the server root, ignoring the name and namespace_path
    #
    #     create_pv: default true, if false, will not create a Persistent Volume for this storage (and also will not create a Persistent Volume Claim)
    #     create_pvc: default true, if false, will not create a Persistent Volume Claim for this storage
    #
    #     ref_existing: special mode, if set, the value needs to match another storage item from the same namespace
    #                   this is used for cases where the same storage is shared by multiple workloads
    #                   so each one can get it's own PV/PVC but all reference the same storage location
    #
    #     pv_subpath: if set, will suffix this subpath to the PV storage path, mostly useful in combination with ref_existing
    #
    #     backup_freq: "daily" / "weekly" / "none"
    #                  default is: "weekly"
    #                  this can also be set at the namespace level to apply to all storages under this namespace
    monitoring = {
      alertmanager = {
        node = "worker1"
        create_pvc = false
      }
      grafana = {
        node = "worker1"
      }
      prometheus = {
        node = "worker1"
        create_pvc = false
        backup_freq = "none"  # metrics data changes a lot and is not critical to backup
      }
    }
    vault = {
      backup_freq = "daily"
      vault = {
        node = "worker1"
      }
    }
    argo = {
      postgres2 = {
        node = "rook"
        rook_storage_request_gi = 10
        backup_freq = "none"
      }
    }
    default = {
      backup_freq = "daily"
      terraformstatedb = {
        node = "worker1"
      }
      rke2-snapshots = {
        node = "controlplane1"
        create_pv = false
        full_path = "/var/lib/rancher/rke2/server/db/snapshots"
      }
    }
    oknesset = {
      data2 = {
        node = "rook"
        rook_shared = true
        rook_storage_request_gi = 250
      }
      airflow-db2 = {
        node = "rook"
        rook_storage_request_gi = 5
        backup_freq = "none"
      }
      airflow-home2 = {
        node = "rook"
        rook_shared = true
        rook_storage_request_gi = 50
        backup_freq = "none"
      }
      site-db2 = {
        node = "rook"
        rook_storage_request_gi = 1
      }
      publicdb = {
        node = "rook"
        rook_storage_request_gi = 20
      }
    }
    budgetkey = {
      postgres = {
        node = "worker1"
      }
      pipelines = {
        node = "worker2"
      }
      elasticsearch = {
        node = "worker2"
      }
      api2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      data-input-db2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      elasticsearch-certs2 = {
        node = "rook"
        rook_shared = true
        rook_storage_request_gi = 1
      }
      kibana-data2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
    }
    odata = {
      ckan = {
        node = "worker2"
      }
      pipelines2 = {
        node = "rook"
        rook_shared = true
        rook_storage_request_gi = 1
      }
      ckan-jobs-db2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      datastore-db = {
        node = "worker2"
      }
      postgresql-data2 = {
        node = "rook"
        rook_storage_request_gi = 15
      }
      pipelines-redis2 = {
        node = "rook"
        rook_storage_request_gi = 5
        backup_freq = "none"
      }
      solr2 = {
        node = "rook"
        rook_storage_request_gi = 5
        backup_freq = "none"  # solr data can be reindexed
      }
    }
    openbus = {
      gtfs3 = {
        node = "rook"
        rook_shared = true
        rook_storage_request_gi = 50
      }
      airflow-db2 = {
        node = "rook"
        rook_storage_request_gi = 20
        backup_freq = "none"
      }
      airflow-home2 = {
        node = "rook"
        rook_shared = true
        rook_storage_request_gi = 5
        backup_freq = "none"
      }
      legacy2 = {
        node = "rook"
        rook_shared = true
        rook_storage_request_gi = 5
      }
      siri-requester2 = {
        node = "rook"
        rook_shared = true
        rook_storage_request_gi = 20
      }
    }
    forum = {
      discourse2 = {
        node = "rook"
        rook_storage_request_gi = 10
      }
      postgres2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      redis3 = {
        node = "worker1"
        backup_freq = "none"
      }
    }
    betaknesset = {
      elasticsearch-data-betaknesset-elasticsearch-es-default-0 = {
        node = "rook"
        rook_storage_request_gi = 15
        pvc_labels_name = "betaknesset-elasticsearch-es-default-0"
      }
      postgres2 = {
        node = "rook"
        rook_storage_request_gi = 20
      }
    }
    datacity = {
      baserow2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      ckan-dgp-db2 = {
        node = "rook"
        rook_storage_request_gi = 15
      }
      ckan-dgp-logs2 = {
        node = "rook"
        rook_storage_request_gi = 5
        backup_freq = "none"
      }
      importer2 = {
        node = "rook"
        rook_storage_request_gi = 15
      }
      mapali2 = {
        node = "rook"
        rook_storage_request_gi = 10
      }
    }
    dear-diary = {
      db2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
    }
    dear-child = {
      db2 = {
        node = "rook"
        rook_storage_request_gi = 5
        create_pvc = false
      }
    }
    leafy = {
      db2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
    }
    migdar = {
      elasticsearch2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      internal-search-ui2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      pipelines2 = {
        node = "rook"
        rook_storage_request_gi = 10
      }
      postgres2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
    }
    openlaw = {
      archive-db2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
    }
    openpension = {
      db2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      ng-db2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
    }
    redash = {
      postgres2 = {
        node = "rook"
        rook_storage_request_gi = 15
      }
    }
    reportit = {
      botkit2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      postgres2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      strapi2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
    }
    resourcesaver = {
      proxy2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
    }
    treebase = {
      db2 = {
        node = "rook"
        rook_storage_request_gi = 15
      }
      importer2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
    }
    wordpress = {
      datacity2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      db2 = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      socialpro-social = {
        node = "rook"
        rook_storage_request_gi = 5
      }
      budgetism = {
        node = "rook"
        rook_storage_request_gi = 5
      }
    }
    meirim = {
      db = {
        node = "rook"
        rook_storage_request_gi = 10
      }
    }
    rook-ceph = {
      kopia-home = {
        node = "rook"
        rook_storage_request_gi = 30
        backup_freq = "none"
      }
      cube-backup-meta = {
        node = "rook"
        rook_storage_request_gi = 20
        backup_freq = "none"
      }
    }
    knesset-mk-tracking = {
      db = {
        node = "rook"
        rook_storage_request_gi = 5
        create_pvc = false
      }
    }
  }
}

resource "null_resource" "rke2_mount_workers_storage" {
  for_each = {
    for name, server in local.rke2_servers : name => server if server.type == "worker" && server.storage != false
  }
  depends_on = [null_resource.rke2_install_workers]
  triggers = {
    counter = 1
    command = <<-EOF
      ssh hasadna-rke2-${each.key} "
        if ! [ -d /mnt/storage ]; then
          mkdir /mnt/storage &&\
          mkfs.ext4 ${each.value.storage} &&\
          echo ${each.value.storage} /mnt/storage ext4 defaults 0 2 >> /etc/fstab &&\
          systemctl daemon-reload &&\
          mount -a
        fi
      "
    EOF
  }
  provisioner "local-exec" {
    command = self.triggers.command
  }
}

resource "null_resource" "rke2_prepare_ceph_storage" {
  for_each = {
    for name, server in local.rke2_servers : name => server if server.ceph_storage != false
  }
  depends_on = [null_resource.rke2_install_workers]
  triggers = {
    counter = 1
    command = <<-EOF
      ssh hasadna-rke2-${each.key} '
        PART=$(lsblk ${each.value.ceph_storage} --output PATH,TYPE | grep " part" | cut -d" " -f1)
        if ! [ -z "$PART" ]; then
          echo existing partition found, you have to manually remove it
          echo by running:  wipefs -a ${each.value.ceph_storage}
        fi
      '
    EOF
  }
  provisioner "local-exec" {
    command = self.triggers.command
  }
}

locals {
  rke2_storage_flat = {
    for s in flatten(
      [
        for namespace, storages in local.rke2_storage: [
          for name, storage in storages : {
            namespace = namespace
            name = name
            node = lookup(storage, "node", false)
            create_pv = lookup(storage, "create_pv", true)
            create_pvc = lookup(storage, "create_pvc", true)
            ref_existing = lookup(storage, "ref_existing", false)
            pv_subpath = lookup(storage, "pv_subpath", "")
            counter = lookup(storage, "counter", 0)
            namespace_path = lookup(storage, "namespace_path", namespace)
            path = lookup(storage, "path", name)
            full_path = lookup(storage, "full_path", "/mnt/storage/${lookup(storage, "namespace_path", namespace)}/${lookup(storage, "path", name)}")
            _base_path = "/mnt/storage"
            rook_shared = lookup(storage, "rook_shared", false)
            rook_storage_request_gi = lookup(storage, "rook_storage_request_gi", false)
            pvc_labels_name = lookup(storage, "pvc_labels_name", "${namespace}-${name}")
            backup_freq = lookup(storage, "backup_freq", try(storages["backup_freq"], "weekly"))
          } if name != "backup_freq"
        ]
      ]
    ) : "${s.namespace}_${s.name}" => s
  }

  # paths to backup per node, used for kopia backups as defined in rke2_backups.tf
  rke2_storage_backup_paths_daily = {
    for k, v in local.rke2_storage_flat : k => {
      path = v.full_path
      server = "hasadna-rke2-${v.node}"
    } if v.ref_existing == false && v.node != "rook" && v.backup_freq == "daily"
  }
  rke2_storage_backup_paths_weekly = {
    for k, v in local.rke2_storage_flat : k => {
      path = v.full_path
      server = "hasadna-rke2-${v.node}"
    } if v.ref_existing == false && v.node != "rook" && v.backup_freq == "weekly"
  }

  # paths to create on each node
  rke2_storage_local_node_mkdir_paths = {
    for k, v in local.rke2_storage_flat : k => {
      counter = v.counter
      node = v.node
      mkdir_path = v.full_path
    } if v.ref_existing == false && v.node != false && v.node != "rook"
  }

  # Persistent Volumes to create for local storage paths
  rke2_storage_pv_create_local = {
    for k, v in local.rke2_storage_flat : k => {
      counter = v.counter
      namespace = v.namespace
      name = v.name
      node = v.ref_existing == false ? v.node : local.rke2_storage_flat["${v.namespace}_${v.ref_existing}"].node
      path = "${v._base_path}/${v.ref_existing == false ? v.namespace_path : local.rke2_storage_flat["${v.namespace}_${v.ref_existing}"].namespace_path}/${v.ref_existing == false ? v.path : local.rke2_storage_flat["${v.namespace}_${v.ref_existing}"].path}${v.pv_subpath}"
    } if v.create_pv && !contains(["rook"], v.ref_existing == false ? v.node : local.rke2_storage_flat["${v.namespace}_${v.ref_existing}"].node)
  }
}

resource "null_resource" "rke2_storage" {
  for_each = local.rke2_storage_local_node_mkdir_paths
  depends_on = [null_resource.rke2_mount_workers_storage]
  triggers = {
    counter = each.value.counter
    command = <<-EOF
      ssh hasadna-rke2-${each.value.node} "mkdir -p ${each.value.mkdir_path}"
    EOF
  }
  provisioner "local-exec" {
    command = self.triggers.command
  }
}

resource "null_resource" "rke2_ensure_storage_namespaces" {
  for_each = toset([for namespace, storages in local.rke2_storage : namespace])
  depends_on = [null_resource.rke2_kubeconfig]
  triggers = {
    command = <<-EOF
      if ! kubectl get namespace ${each.key} >/dev/null 2>&1; then
        echo "creating namespace ${each.key}"
        kubectl create namespace ${each.key}
      else
        echo "Namespace ${each.key} already exists"
      fi
    EOF
  }
  provisioner "local-exec" {
    command = self.triggers.command
    environment = {
      KUBECONFIG = var.rke2_kubeconfig_path
    }
  }
}

resource "kubernetes_storage_class" "rke2_local_storage" {
  depends_on = [null_resource.rke2_kubeconfig]
  provider = kubernetes.rke2
  metadata {
    name = "local-storage"
  }
  storage_provisioner  = "kubernetes.io/no-provisioner"
  volume_binding_mode  = "WaitForFirstConsumer"
  reclaim_policy       = "Retain"
}

resource "kubernetes_persistent_volume" "rke2_storage" {
  for_each = local.rke2_storage_pv_create_local
  depends_on = [null_resource.rke2_kubeconfig, null_resource.rke2_storage]
  provider = kubernetes.rke2
  metadata {
    name = "${each.value.namespace}-${each.value.name}"
    labels = {
      "app.kubernetes.io/name" = "${each.value.namespace}-${each.value.name}"
      "app.kubernetes.io/managed-by" = "terraform-hasadna-rke2-storage"
    }
  }
  spec {
    storage_class_name = kubernetes_storage_class.rke2_local_storage.metadata[0].name
    capacity = {
      storage = "500Gi"
    }
    access_modes = ["ReadWriteMany"]
    node_affinity {
      required {
        node_selector_term {
          match_expressions {
            key      = "kubernetes.io/hostname"
            operator = "In"
            values = [each.value.node]
          }
        }
      }
    }
    persistent_volume_source {
      local {
        path = each.value.path
      }
    }
  }
}

resource "kubernetes_persistent_volume_claim" "rke2_storage" {
  for_each = {for k, v in local.rke2_storage_flat : k => v if v.create_pvc && v.create_pv && v.node != "rook"}
  depends_on = [kubernetes_persistent_volume.rke2_storage, null_resource.rke2_ensure_storage_namespaces]
  provider = kubernetes.rke2
  wait_until_bound = false
  metadata {
    name = each.value.name
    namespace = each.value.namespace
    labels = {
      "app.kubernetes.io/name" = "${each.value.namespace}-${each.value.name}"
      "app.kubernetes.io/managed-by" = "terraform-hasadna-rke2-storage"
    }
  }
  spec {
    storage_class_name = kubernetes_storage_class.rke2_local_storage.metadata[0].name
    resources {
      requests = {
        storage = "500Gi"
      }
    }
    access_modes = ["ReadWriteMany"]
    selector {
      match_labels = {
        "app.kubernetes.io/name" = "${each.value.namespace}-${each.value.name}"
        "app.kubernetes.io/managed-by" = "terraform-hasadna-rke2-storage"
      }
    }
  }
}

resource "kubernetes_persistent_volume_claim" "rke2_storage_rook_block" {
  for_each = {for k, v in local.rke2_storage_flat : k => v if v.node == "rook" && v.rook_shared == false && v.create_pvc && v.create_pv}
  depends_on = [null_resource.rke2_ensure_storage_namespaces]
  provider = kubernetes.rke2
  wait_until_bound = false
  metadata {
    name = each.value.name
    namespace = each.value.namespace
    labels = {
      "app.kubernetes.io/name" = each.value.pvc_labels_name
      "app.kubernetes.io/managed-by" = "terraform-hasadna-rke2-storage"
      "hasadna/iac-storage-backup-freq" = each.value.backup_freq
    }
  }
  spec {
    storage_class_name = "rook-ceph-block"
    resources {
      requests = {
        storage = "${each.value.rook_storage_request_gi}Gi"
      }
    }
    access_modes = ["ReadWriteOnce"]
  }
}

resource "kubernetes_persistent_volume_claim" "rke2_storage_rook_shared" {
  for_each = {for k, v in local.rke2_storage_flat : k => v if v.node == "rook" && v.rook_shared == true && v.create_pvc && v.create_pv}
  depends_on = [null_resource.rke2_ensure_storage_namespaces]
  provider = kubernetes.rke2
  wait_until_bound = false
  metadata {
    name = each.value.name
    namespace = each.value.namespace
    labels = {
      "app.kubernetes.io/name" = each.value.pvc_labels_name
      "app.kubernetes.io/managed-by" = "terraform-hasadna-rke2-storage"
      "hasadna/iac-storage-backup-freq" = each.value.backup_freq
    }
  }
  spec {
    storage_class_name = "rook-cephfs-shared"
    resources {
      requests = {
        storage = "${each.value.rook_storage_request_gi}Gi"
      }
    }
    access_modes = ["ReadWriteMany"]
  }
}

resource "terraform_data" "rke2_storage_rook_block_pv_only_rbd" {
  for_each = {for k, v in local.rke2_storage_flat : k => v if v.node == "rook" && v.rook_shared == false && !v.create_pvc && v.create_pv}
  depends_on = [null_resource.rke2_ensure_storage_namespaces]
  triggers_replace = {
    command = <<EOF
import json
import subprocess

PVNAME = "hasadna-pv-${each.value.namespace}-${each.value.name}"
PVSIZE_MB = ${each.value.rook_storage_request_gi} * 1024
PVSIZE_BYTES = PVSIZE_MB * 1024 * 1024
res = subprocess.run(["rbd", "info", f"replicapool/{PVNAME}", "--format=json"], capture_output=True, text=True)
if res.returncode != 0:
  subprocess.check_call(["rbd", "create", f"replicapool/{PVNAME}", "--size", str(PVSIZE_MB)])
else:
  if json.loads(res.stdout)["size"] != PVSIZE_BYTES:
    subprocess.check_call(["rbd", "resize", f"replicapool/{PVNAME}", "--size", str(PVSIZE_MB)])
EOF
  }
  provisioner "local-exec" {
    command = self.triggers_replace.command
    interpreter = ["kubectl", "exec", "-n", "rook-ceph", "deploy/rook-ceph-toolbox", "--", "python", "-c"]
  }
}

resource "kubernetes_persistent_volume_v1" "rke2_storage_rook_block_pv_only_rbd" {
  for_each = {for k, v in local.rke2_storage_flat : k => v if v.node == "rook" && v.rook_shared == false && !v.create_pvc && v.create_pv}
  depends_on = [terraform_data.rke2_storage_rook_block_pv_only_rbd]
  provider = kubernetes.rke2
  metadata {
    name = "hasadna-pv-${each.value.namespace}-${each.value.name}"
    labels = {
      "app.kubernetes.io/name" = "hasadna-pv-${each.value.namespace}-${each.value.name}"
      "app.kubernetes.io/managed-by" = "terraform-hasadna-rke2-storage"
      "hasadna/iac-storage-backup-freq" = each.value.backup_freq
    }
  }
  spec {
    capacity = {
      storage = "${each.value.rook_storage_request_gi}Gi"
    }
    volume_mode = "Filesystem"
    access_modes = ["ReadWriteOnce"]
    persistent_volume_reclaim_policy = "Retain"
    storage_class_name = ""
    persistent_volume_source {
      csi {
        driver = "rook-ceph.rbd.csi.ceph.com"
        volume_handle = "hasadna-pv-${each.value.namespace}-${each.value.name}"
        fs_type = "ext4"
        volume_attributes = {
          clusterID = "rook-ceph"
          imageFeatures = "layering,fast-diff,object-map,deep-flatten,exclusive-lock"
          journalPool = "replicapool"
          pool = "replicapool"
          staticVolume = "true"
        }
        node_stage_secret_ref {
          name = "rook-csi-rbd-node"
          namespace = "rook-ceph"
        }
        controller_expand_secret_ref {
          name = "rook-csi-rbd-provisioner"
          namespace = "rook-ceph"
        }
      }
    }
  }
}
