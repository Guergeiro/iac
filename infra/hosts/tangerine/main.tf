resource "hcloud_primary_ip" "ipv4" {
  name        = "tangerine-ipv4"
  location    = "hel1"
  type        = "ipv4"
  auto_delete = false
}

resource "hcloud_primary_ip" "ipv6" {
  name        = "tangerine-ipv6"
  location    = "hel1"
  type        = "ipv6"
  auto_delete = false
}

resource "hcloud_firewall" "firewall-ssh" {
  name = "firewall-ssh"
  rule {
    direction = "in"
    protocol  = "tcp"
    port      = "22"
    source_ips = [
      "0.0.0.0/0",
      "::/0"
    ]
  }
}

resource "hcloud_firewall" "firewall-wireguard" {
  name = "firewall-wireguard"
  rule {
    direction = "in"
    protocol  = "udp"
    port      = "51820"
    source_ips = [
      "0.0.0.0/0",
      "::/0"
    ]
  }
}

resource "hcloud_server" "server" {
  name               = "tangerine"
  server_type        = "cx23"
  location           = "hel1"
  delete_protection  = true
  rebuild_protection = true
  public_net {
    ipv4_enabled = true
    ipv4         = hcloud_primary_ip.ipv4.id
    ipv6_enabled = true
    ipv6         = hcloud_primary_ip.ipv6.id
  }
  firewall_ids = [hcloud_firewall.firewall-ssh.id, hcloud_firewall.firewall-wireguard.id]
}

resource "cloudflare_dns_record" "records_zone_a" {
  for_each = {
    "A"    = hcloud_primary_ip.ipv4.ip_address
    "AAAA" = cidrhost(hcloud_primary_ip.ipv6.ip_network, 1)
  }
  zone_id = var.zone_a.zone_id
  type    = each.key
  name    = "tangerine.${var.zone_a.domain}"
  content = each.value
  ttl     = 1
  proxied = false
  comment = join(" - ", var.tags)
}

resource "cloudflare_dns_record" "records_zone_b" {
  for_each = {
    "A"    = hcloud_primary_ip.ipv4.ip_address
    "AAAA" = cidrhost(hcloud_primary_ip.ipv6.ip_network, 1)
  }
  zone_id = var.zone_b.zone_id
  type    = each.key
  name    = "tangerine.${var.zone_b.domain}"
  content = each.value
  ttl     = 1
  proxied = false
  comment = join(" - ", var.tags)
}

locals {
  master_key_location = "${var.secrets_location}/id_ed25519.pub"
  ssh_keys = {
    "master" = local.master_key_location
  }
  backups_authorized_keys = merge({
    "host-orange" = "${var.secrets_location}/orange/ssh_host_ed25519_key.pub"
    "host-pear"   = "${var.secrets_location}/pear/ssh_host_ed25519_key.pub"
  }, local.ssh_keys)
}

resource "hcloud_ssh_key" "main" {
  for_each   = local.ssh_keys
  name       = each.key
  public_key = file(each.value)
}

# Hetzner doesn't provide wo password
resource "random_password" "backups_password" {
  length           = 128
  override_special = "^!$%/()=?+#-.,;:~*@{}_&"
}

resource "hcloud_storage_box" "backups" {
  name             = "backups"
  storage_box_type = "bx11"
  location         = "hel1"
  # We don't care about the password as we access via ssh key, but field is
  # required
  password = random_password.backups_password.result

  ssh_keys = [for key in hcloud_ssh_key.main : key.public_key]

  access_settings = {
    ssh_enabled          = true
    reachable_externally = true
  }

  snapshot_plan = {
    max_snapshots = 3
    minute        = 0
    hour          = 4
    day_of_month  = 1
  }

  delete_protection = true

  lifecycle {
    ignore_changes = [
      ssh_keys
    ]

    prevent_destroy = true
  }
}

# Upload keys on already created storage box
resource "terraform_data" "storage_box_ssh_key_sync" {
  for_each = local.backups_authorized_keys
  input    = filemd5(each.value)

  triggers_replace = [
    hcloud_storage_box.backups.id,
    filemd5(each.value)
  ]

  depends_on = [
    hcloud_storage_box.backups,
  ]

  provisioner "local-exec" {
    command = <<-EOT
      ssh -p 23 -o 'StrictHostKeyChecking=no' \
        ${hcloud_storage_box.backups.username}@${hcloud_storage_box.backups.server} \
        install-ssh-key < ${each.value}
    EOT
  }
}
