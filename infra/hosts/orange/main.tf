module "tunnel" {
  source      = "../../modules/cloudflare_tunnel"
  account_id  = var.account_id
  tunnel_name = var.tunnel_name
  services    = var.services
  zone_a      = var.zone_a
  tags        = var.tags
}

resource "cloudflare_dns_record" "tunnel_records_zone_b" {
  for_each = var.zone_b != null ? var.services : {}

  zone_id = var.zone_b.zone_id
  type    = "CNAME"
  name    = each.key
  content = each.key == "*" ? "${var.zone_a.domain}" : "${each.key}.${var.zone_a.domain}"
  ttl     = 1
  proxied = true
  comment = join(" - ", var.tags)
}

# The default ruleset needs to be imported because you cannot access while in
# free plan.
resource "cloudflare_ruleset" "default_redirect" {
  zone_id = var.zone_b.zone_id
  name    = "default"
  phase   = "http_request_dynamic_redirect"
  kind    = "zone"
  rules = [
    {
      expression  = "true"
      action      = "redirect"
      description = "Redirect all traffic from ${var.zone_b.domain} to ${var.zone_a.domain}"
      action_parameters = {
        from_value = {
          preserve_query_string = true
          status_code           = 301
          target_url = {
            expression = "wildcard_replace(http.request.full_uri, r\"https://*.quintabreno.com/*\", r\"https://$${1}.quintadobreno.com/$${2}\")"
          }
        }
      }
    }
  ]
}
