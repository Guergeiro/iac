{
  flake.nixosModules."orange-traefik" =
    { config, ... }:
    {
      garden.docker.networks."proxy-network".enable = true;

      virtualisation.oci-containers.containers."traefik" = {
        image = config.docker-images.traefik;
        cmd = [
          "--global.checknewversion=false"
          "--global.sendanonymoususage=false"
          # "--api.insecure=true"
          "--providers.docker"
          "--providers.docker.exposedbydefault=false"
          "--entrypoints.web.address=:80"
          "--log.level=DEBUG"
          "--providers.docker.network=proxy-network"
        ];
        networks = [
          "cloudflare-tunnel"
          "proxy-network"
        ];
        extraOptions = [
          "--add-host=host.docker.internal:host-gateway"
        ];
        volumes = [
          "/var/run/docker.sock:/var/run/docker.sock"
        ];
        labels = {
          "traefik.enable" = "true";
          "traefik.docker.network" = "proxy-network";
          # traefik.http.services.traefik.loadbalancer.server.port = "8080";

          # traefik.http.routers.traefik.entrypoints = "web";
          # traefik.http.routers.traefik.rule = "Host(`traefik.brenosalles.com`)";
        };
      };
    };
}
