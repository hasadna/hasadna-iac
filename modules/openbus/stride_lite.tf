# stride-lite's database: ClickHouse, alone, on the internal network
# (https://github.com/NoamGaash/stride-lite). Everything else - the API, the
# schema migrations and the ingest jobs - runs in the cluster from the image that
# repository publishes, in hasadna-k8s apps/openbus, the way open-bus-stride-api
# runs against hasadna-stride-db.
#
# Nothing here is fetched from that repository. This file installs a pinned
# ClickHouse from its official apt repository and writes its configuration, so a
# change to the server is a change to this file.

locals {
  stride_lite_lan_ip             = "172.16.0.17"
  stride_lite_lan_cidr           = "172.16.0.0/16"
  stride_lite_clickhouse_version = "26.10.3.7"
  # The 400 GB disk. Kamatera attaches the second disk as /dev/sdb; the
  # provisioner formats it only if it is about that size and blank.
  stride_lite_data_device = "/dev/sdb"

  stride_lite_clickhouse_config = <<-EOF
    <clickhouse>
        <listen_host>127.0.0.1</listen_host>
        <listen_host>${local.stride_lite_lan_ip}</listen_host>
        <logger><level>warning</level></logger>
        <!-- Dates are read and written in UTC, whatever the server's clock is set to. -->
        <timezone>UTC</timezone>
        <!-- The packaged config keeps these system log tables with no TTL, and they
             grow without bound. The API reads none of them. -->
        <query_log remove="1"/>
        <trace_log remove="1"/>
        <query_thread_log remove="1"/>
        <query_views_log remove="1"/>
        <part_log remove="1"/>
        <background_schedule_pool_log remove="1"/>
        <text_log remove="1"/>
        <metric_log remove="1"/>
        <error_log remove="1"/>
        <instrumentation_trace_log remove="1"/>
        <query_metric_log remove="1"/>
        <asynchronous_metric_log remove="1"/>
        <iceberg_metadata_log remove="1"/>
        <delta_lake_metadata_log remove="1"/>
        <opentelemetry_span_log remove="1"/>
        <crash_log remove="1"/>
        <processors_profile_log remove="1"/>
        <asynchronous_insert_log remove="1"/>
        <backup_log remove="1"/>
        <s3queue_log remove="1"/>
        <blob_storage_log remove="1"/>
        <aggregated_zookeeper_log remove="1"/>
        <zookeeper_connection_log remove="1"/>
        <!-- The mark cache counts against the server's memory; its default is 5 GiB. -->
        <mark_cache_size>1073741824</mark_cache_size>
        <!-- Read by the cluster's Prometheus (hasadna-k8s apps/monitoring). -->
        <prometheus>
            <endpoint>/metrics</endpoint>
            <port>9363</port>
            <metrics>true</metrics>
            <events>true</events>
            <asynchronous_metrics>true</asynchronous_metrics>
        </prometheus>
    </clickhouse>
  EOF

  # Two users, both reachable only from the internal network. The API's is
  # read-only (readonly=2 lets it set per-query limits, as the API does) and
  # reads system tables for its /status and /ops pages; the
  # other runs the migrations and the ingest jobs. `default` is removed.
  stride_lite_clickhouse_users = <<-EOF
    <clickhouse>
        <profiles>
            <api><readonly>2</readonly></api>
        </profiles>
        <users>
            <default remove="remove"/>
            <api>
                <password_sha256_hex>${sha256(random_password.stride_lite_clickhouse["api"].result)}</password_sha256_hex>
                <networks><ip>${local.stride_lite_lan_cidr}</ip></networks>
                <profile>api</profile>
                <quota>default</quota>
                <grants>
                    <query>GRANT SELECT ON stride.*</query>
                    <query>GRANT SELECT ON system.*</query>
                </grants>
            </api>
            <stride>
                <password_sha256_hex>${sha256(random_password.stride_lite_clickhouse["stride"].result)}</password_sha256_hex>
                <networks><ip>127.0.0.1</ip><ip>${local.stride_lite_lan_cidr}</ip></networks>
                <profile>default</profile>
                <quota>default</quota>
                <grants><query>GRANT ALL ON *.*</query></grants>
            </stride>
        </users>
    </clickhouse>
  EOF

  stride_lite_provision = <<-EOF
    set -euo pipefail
    export DEBIAN_FRONTEND=noninteractive

    # The firewall first: the server has a public address, and whatever fails
    # further down must fail behind it. SSH from the access point only;
    # ClickHouse, its metrics and the node's metrics from the internal network
    # only. Rules are added before the old ones are removed, never reset, so a
    # later run does not open the server or cut its own connection.
    command -v ufw >/dev/null || { apt-get update; apt-get install -y ufw; }
    SSH_RULE="allow from ${var.hasadna_ssh_access_point_public_ip} to any port 22 proto tcp"
    LAN_RULE="allow from ${local.stride_lite_lan_cidr} to ${local.stride_lite_lan_ip} port 8123,9000,9100,9363 proto tcp"
    ufw $SSH_RULE
    ufw $LAN_RULE
    ufw default allow outgoing
    ufw default deny incoming
    ufw default deny routed
    ufw --force enable
    ufw show added | sed -n 's/^ufw //p' | while read -r rule; do
      [ "$rule" = "$SSH_RULE" ] || [ "$rule" = "$LAN_RULE" ] || ufw --force delete $rule </dev/null
    done

    # The data disk, formatted once: it is the database, and formatting it is the
    # one destructive step here. Either it already carries our label, or it has to
    # be the size we ordered and read as zeros. blkid alone cannot say that: it
    # exits the same way for a blank disk and for one it could not read.
    DEV=${local.stride_lite_data_device}
    if [ "$(blkid -p -s LABEL -o value "$DEV")" != clickhouse ]; then
      gb=$(( $(blockdev --getsize64 "$DEV") / 1000000000 ))
      if [ "$gb" -lt 380 ] || [ "$gb" -gt 450 ]; then
        echo "$DEV is $gb GB, not the 400 GB data disk: not formatting it" >&2; exit 1
      fi
      if ! cmp -n 16777216 "$DEV" /dev/zero; then
        echo "$DEV is not blank, or could not be read: not formatting it" >&2; exit 1
      fi
      mkfs.ext4 -L clickhouse "$DEV"
    fi
    mkdir -p /var/lib/clickhouse
    grep -q '^LABEL=clickhouse ' /etc/fstab || echo 'LABEL=clickhouse /var/lib/clickhouse ext4 defaults,noatime 0 2' >> /etc/fstab
    systemctl daemon-reload
    mount -a
    mounted=$(findmnt -nro SOURCE --mountpoint /var/lib/clickhouse || true)
    if [ "$mounted" != "$DEV" ]; then
      echo "/var/lib/clickhouse is on '$mounted', not $DEV: not starting ClickHouse" >&2; exit 1
    fi
    # The same condition at every boot: without the disk ClickHouse would start
    # empty, on the system disk.
    mkdir -p /etc/systemd/system/clickhouse-server.service.d
    printf '[Unit]\nRequiresMountsFor=/var/lib/clickhouse\n' > /etc/systemd/system/clickhouse-server.service.d/data-disk.conf
    systemctl daemon-reload

    apt-get update
    apt-get install -y apt-transport-https ca-certificates curl gnupg prometheus-node-exporter
    curl -fsSL https://packages.clickhouse.com/rpm/lts/repodata/repomd.xml.key | gpg --dearmor --yes -o /usr/share/keyrings/clickhouse-keyring.gpg
    echo "deb [signed-by=/usr/share/keyrings/clickhouse-keyring.gpg] https://packages.clickhouse.com/deb stable main" > /etc/apt/sources.list.d/clickhouse.list
    apt-get update
    V=${local.stride_lite_clickhouse_version}
    apt-mark unhold clickhouse-server clickhouse-client clickhouse-common-static 2>/dev/null || true
    apt-get install -y --allow-downgrades clickhouse-common-static=$V clickhouse-server=$V clickhouse-client=$V
    apt-mark hold clickhouse-server clickhouse-client clickhouse-common-static
    chown -R clickhouse:clickhouse /var/lib/clickhouse

    echo '${base64encode(local.stride_lite_clickhouse_config)}' | base64 -d > /etc/clickhouse-server/config.d/stride-lite.xml
    echo '${base64encode(local.stride_lite_clickhouse_users)}' | base64 -d > /etc/clickhouse-server/users.d/stride-lite.xml
    chown clickhouse:clickhouse /etc/clickhouse-server/config.d/stride-lite.xml /etc/clickhouse-server/users.d/stride-lite.xml
    chmod 0640 /etc/clickhouse-server/users.d/stride-lite.xml
    systemctl enable clickhouse-server
    systemctl restart clickhouse-server

    echo 'ARGS="--web.listen-address=${local.stride_lite_lan_ip}:9100"' > /etc/default/prometheus-node-exporter
    systemctl restart prometheus-node-exporter
  EOF

  stride_lite_first_login = <<-EOF
    set -eu
    mkdir -p ~/.ssh
    echo '${base64encode(var.hasadna_authorized_keys)}' | base64 -d > ~/.ssh/authorized_keys
    chmod 700 ~/.ssh
    chmod 600 ~/.ssh/authorized_keys
    # sshd keeps the first value it reads, so this file has to sort first.
    echo 'PasswordAuthentication no' > /etc/ssh/sshd_config.d/00-keys-only.conf
    sshd -t
    systemctl restart ssh
  EOF

  stride_lite_ssh_access = <<-EOF
    set -euo pipefail
    cd ~/.ssh
    IP=${kamatera_server.stride_lite.public_ips[0]}
    ID=${kamatera_server.stride_lite.id}
    printf 'HostName %s\nUser root\nUserKnownHostsFile ~/.ssh/stride-lite.known_hosts\nStrictHostKeyChecking yes\n' "$IP" > stride-lite.conf
    grep -qs '^Host stride-lite$' config || printf '\nHost stride-lite\n  Include stride-lite.conf\n' >> config

    if ! grep -qsxF "# $ID $IP" stride-lite.known_hosts; then
      # A new server may not answer yet.
      for _ in $(seq 30); do
        keys=$(ssh-keyscan -T 5 "$IP" 2>/dev/null || true)
        [ -z "$keys" ] || break
        sleep 5
      done
      [ -n "$keys" ] || { echo "no SSH host key from $IP" >&2; exit 1; }
      printf '# %s %s\n%s\n' "$ID" "$IP" "$keys" > stride-lite.known_hosts
    fi
    scp authorized_keys stride-lite:.ssh/authorized_keys
  EOF
}

resource "kamatera_server" "stride_lite" {
  name          = "hasadna-stride-lite"
  datacenter_id = "IL"
  cpu_type      = "B"
  cpu_cores     = 2
  ram_mb        = 8192
  # The second disk is ClickHouse's data; the database is about 270 GB.
  disk_sizes_gb = [30, 400]
  billing_cycle = "monthly"
  image_id      = var.kamatera_image_israel_ubuntu_2404_id

  # wan for the way out: ClickHouse reads the SIRI and GTFS archives from S3
  # itself. Its firewall admits nothing from it but SSH from the access point.
  network {
    name = "wan"
  }

  network {
    name = "lan-82145-hasadna"
    ip   = local.stride_lite_lan_ip
  }

  lifecycle {
    ignore_changes = [disk_sizes_gb]
  }
}

resource "random_password" "stride_lite_clickhouse" {
  for_each = toset(["api", "stride"])
  length   = 32
  special  = false
}

# The one login with the password Kamatera generated, from wherever Terraform
# runs, as rke2_init_ssh does for a new node. It installs the access point's key
# and turns password logins off; every later connection is the access point's.
resource "null_resource" "stride_lite_first_login" {
  triggers = {
    server = kamatera_server.stride_lite.id
  }
  provisioner "local-exec" {
    interpreter = ["bash", "-c"]
    environment = {
      SSHPASS = kamatera_server.stride_lite.generated_password
      IP      = kamatera_server.stride_lite.public_ips[0]
      SETUP   = local.stride_lite_first_login
    }
    # Only ssh's own failure, 255, is retried: a new server may not answer yet.
    command = <<-EOF
      for _ in $(seq 30); do
        rc=0
        sshpass -e ssh -o ConnectTimeout=10 -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null "root@$IP" "$SETUP" || rc=$?
        [ "$rc" = 255 ] || exit "$rc"
        sleep 10
      done
      echo "no SSH from $IP" >&2
      exit 1
    EOF
  }
}

# `ssh stride-lite` on the access point. The address and the host key are in files
# of their own, which a new server overwrites. The key is taken from the network
# once per server and checked on every connection after that, so a key that
# changes under the same server fails instead of being accepted.
resource "null_resource" "stride_lite_ssh_access_point" {
  depends_on = [null_resource.stride_lite_first_login, var.hasadna_ssh_access_point_provision]
  triggers = {
    server          = kamatera_server.stride_lite.id
    address         = kamatera_server.stride_lite.public_ips[0]
    authorized_keys = var.hasadna_authorized_keys
    version         = 1
  }
  provisioner "remote-exec" {
    connection {
      host        = var.hasadna_ssh_access_point_public_ip
      private_key = var.ssh_private_key
      port        = var.hasadna_ssh_access_point_ssh_port
    }
    inline = ["echo '${base64encode(local.stride_lite_ssh_access)}' | base64 -d | bash"]
  }
}

# Runs again whenever the server, the script, the version or a password changes.
resource "null_resource" "stride_lite_clickhouse" {
  depends_on = [null_resource.stride_lite_ssh_access_point]
  triggers = {
    server    = kamatera_server.stride_lite.id
    provision = sha256(local.stride_lite_provision)
  }
  provisioner "remote-exec" {
    connection {
      host        = var.hasadna_ssh_access_point_public_ip
      private_key = var.ssh_private_key
      port        = var.hasadna_ssh_access_point_ssh_port
    }
    inline = [
      "echo '${base64encode(local.stride_lite_provision)}' | base64 -d | ssh stride-lite bash",
    ]
  }
}

# A copy of the built database, in ClickHouse's own backup format: restoring it takes
# an hour where rebuilding from openbus-stride-public takes days. Public-read like that
# bucket, since everything in it is already public.
resource "aws_s3_bucket" "clickhouse_backup" {
  bucket = "openbus-clickhouse-backup"
}

resource "aws_s3_bucket_public_access_block" "clickhouse_backup" {
  bucket                  = aws_s3_bucket.clickhouse_backup.id
  block_public_acls       = true
  block_public_policy     = false
  ignore_public_acls      = true
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "clickhouse_backup" {
  bucket     = aws_s3_bucket.clickhouse_backup.id
  depends_on = [aws_s3_bucket_public_access_block.clickhouse_backup]
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = "*"
      Action    = ["s3:GetObject", "s3:ListBucket"]
      Resource  = [aws_s3_bucket.clickhouse_backup.arn, "${aws_s3_bucket.clickhouse_backup.arn}/*"]
    }]
  })
}

# What the ingest jobs write the backup with.
resource "aws_iam_user" "clickhouse_backup" {
  name = "openbus-clickhouse-backup"
}

resource "aws_iam_access_key" "clickhouse_backup" {
  user = aws_iam_user.clickhouse_backup.name
}

resource "aws_iam_user_policy" "clickhouse_backup" {
  name = "openbus-clickhouse-backup-policy"
  user = aws_iam_user.clickhouse_backup.name
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = ["s3:ListBucket", "s3:GetObject", "s3:PutObject", "s3:DeleteObject", "s3:AbortMultipartUpload"]
        Resource = [
          aws_s3_bucket.clickhouse_backup.arn,
          "${aws_s3_bucket.clickhouse_backup.arn}/*",
        ]
      },
      {
        # The first load restores from the public backup stride-lite already has,
        # in another account; a signed request across accounts also needs this
        # side's allow. Remove once the backup above has been published.
        Effect   = "Allow"
        Action   = ["s3:ListBucket", "s3:GetObject"]
        Resource = ["arn:aws:s3:::stride-lite-backup-621816331709", "arn:aws:s3:::stride-lite-backup-621816331709/*"]
      },
    ]
  })
}

# Read by hasadna-k8s apps/openbus as ~vault:Projects/OBus/stride-lite:<key>~.
resource "vault_kv_secret_v2" "stride_lite" {
  mount = "/kv"
  name  = "Projects/OBus/stride-lite"
  data_json = jsonencode({
    clickhouse_api_password    = random_password.stride_lite_clickhouse["api"].result
    clickhouse_stride_password = random_password.stride_lite_clickhouse["stride"].result
    aws_access_key_id          = aws_iam_access_key.clickhouse_backup.id
    aws_secret_access_key      = aws_iam_access_key.clickhouse_backup.secret
    backup_bucket              = aws_s3_bucket.clickhouse_backup.bucket
  })
}

# /status queries ClickHouse, so it fails when the database is down; /healthz
# answers for the API's process alone.
resource "statuscake_uptime_check" "stride_lite" {
  name           = "stride-lite-api"
  check_interval = 60 * 5
  confirmation   = 3
  trigger_rate   = 5
  http_check {
    status_codes     = [204, 205, 206, 303, 400, 401, 403, 404, 405, 406, 408, 410, 413, 444, 429, 494, 495, 496, 499, 500, 501, 502, 503, 504, 505, 506, 507, 508, 509, 510, 511, 521, 522, 523, 524, 520, 598, 599]
    validate_ssl     = true
    follow_redirects = true
    timeout          = 40
    user_agent       = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/138.0.0.0 Safari/537.36 (hasadna-iac apps-sites statuscake)"
  }
  monitored_resource {
    address = "https://open-bus-api.${var.cloudflare_zone_hasadna_org_il.name}/status"
  }
  contact_groups = ["35660"] # DevOps contact group
}
