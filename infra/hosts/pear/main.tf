module "tunnel" {
  source      = "../../modules/cloudflare_tunnel"
  account_id  = var.account_id
  tunnel_name = var.tunnel_name
  services    = var.services
  zone_a      = var.zone_a
  tags        = var.tags
}
