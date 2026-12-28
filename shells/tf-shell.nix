{ inputs, ... }:
let
  vars = [
    "cf_api_token"
    "hetzner_api_token"
    "aws_access_key_id"
    "aws_secret_access_key"
  ];

  secrets = [
    "access_key_id"
    "secret_access_key"
  ];
in
{

  imports = [
    inputs.agenix-shell.flakeModules.default
  ];

  agenix-shell = {
    secrets = (
      builtins.listToAttrs (
        map (var: {
          name = var;
          value = {
            file = "${inputs.nix-secrets}/infra/${var}.age";
            name = "TF_VAR_${var}";
          };
        }) vars
      )
      // (builtins.listToAttrs (
        map (secret: {
          name = secret;
          value = {
            file = "${inputs.nix-secrets}/infra/${secret}.age";
            name = "AWS_${inputs.nixpkgs.lib.toUpper secret}";
          };
        }) secrets
      ))
    );
  };

  perSystem =
    {
      pkgs,
      self',
      config,
      lib,
      ...
    }:
    let
      inherit (import ./_hooks.nix pkgs) hooksEnv;
    in
    {

      devShells.tf-shell = pkgs.mkShellNoCC {
        inputsFrom = [ self'.devShells.default ];

        shellHook = ''
          source ${lib.getExe config.agenix-shell.installationScript}
        '';

        packages = [
          pkgs.openssh
          pkgs.opentofu
          pkgs.openssl
          # Create a wrapper executable named "terraform" that proxies to opentofu
          (pkgs.writeShellScriptBin "terraform" ''
            exec ${pkgs.opentofu}/bin/tofu "$@"
          '')

          (pkgs.writeShellScriptBin "tf-init" ''
            exec ${lib.getExe pkgs.opentofu} -chdir=hosts/$1 init -backend-config=../../env-backend/$1.tfbackend -var-file=../../env-vars/$1.tfvars
          '')
          (pkgs.writeShellScriptBin "tf-validate" ''
            exec ${lib.getExe pkgs.opentofu} -chdir=hosts/$1 validate -var-file=../../env-vars/$1.tfvars
          '')
          (pkgs.writeShellScriptBin "tf-plan" ''
            exec ${lib.getExe pkgs.opentofu} -chdir=hosts/$1 plan -var-file=../../env-vars/$1.tfvars -out=tfplan
          '')
          (pkgs.writeShellScriptBin "tf-apply" ''
            exec ${lib.getExe pkgs.opentofu} -chdir=hosts/$1 apply tfplan
          '')
          (pkgs.writeShellScriptBin "tf-destroy-plan" ''
            exec ${lib.getExe pkgs.opentofu} -chdir=hosts/$1 plan -destroy -var-file=../../env-vars/$1.tfvars -out=tfdestroyplan
          '')
          (pkgs.writeShellScriptBin "tf-destroy-apply" ''
            exec ${lib.getExe pkgs.opentofu} -chdir=hosts/$1 apply tfdestroyplan
          '')
          (pkgs.writeShellScriptBin "tf-decrypt" ''
            exec ${lib.getExe pkgs.openssl} enc -d -aes-256-cbc -pbkdf2 -in env-vars/$1.tfvars.enc -out env-vars/$1.tfvars
          '')
          (pkgs.writeShellScriptBin "tf-encrypt" ''
            exec ${lib.getExe pkgs.openssl} enc -aes-256-cbc -pbkdf2 -in env-vars/$1.tfvars -out env-vars/$1.tfvars.enc
          '')
        ];

        env = hooksEnv // {
          TF_VAR_secrets_location = "${inputs.nix-secrets}";
        };
      };
    };
}
