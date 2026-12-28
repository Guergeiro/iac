# iac

## Table of Contents

- [About and Disclaimer](#about-and-disclaimer)
- [Author](#author)
- [New hosts](#new-hosts)
- [Existing hosts](#existing-hosts)
- [License](#license)

## About and Disclaimer

This repository is merely for personal use. It's not private since someone might
find it useful and, even for me, it saves the pain of login while in a strangers
computer.

The purpose of this reposity is when I start a freshly Linux image, I can
configure it with all appropriate applications and UI. If you want to use it, do
it at your own risk.

## New hosts

1. Boot from live installer.

2. Set password of `nixos` user to enable ssh:
  ```bash
  passwd
  ```

3. Get the IP address of the machine:
  ```bash
  ip addr
  ```

Now that we have the IP address, let's do everything in our own terminal for better keybinds support.

1. SSH into machine for better terminal support:
  ```bash
  ssh nixos@<ip-address>
  ```

2. Generate base config to make sure `hardware-configuration.nix` is generated.
  ```bash
  nixos-generate-config --no-filesystems --flake --dir .
  ```

3. Adapt `hardware-configuration.nix` of your flake based on the generated one.

Now outside the machine, prepare the files needed by agenix during the initial
installation.

1. Decrypt the host's SSH private keys and keep them outside the repository:
  ```bash
  mkdir -p /tmp/${host}/extra-files/persistent/etc/ssh
  ```

2. Copy the decrypted keys into the extra-files directory:
  ```bash
  install -m 600 /path/to/ssh_host_ed25519_key \
    /tmp/${host}/extra-files/persistent/etc/ssh/ssh_host_ed25519_key
  install -m 600 /path/to/ssh_host_rsa_key \
    /tmp/${host}/extra-files/persistent/etc/ssh/ssh_host_rsa_key
  chmod 700 /tmp/${host}/extra-files/persistent/etc/ssh
  ```

  The directory should look like this:
  ```text
  /tmp/${host}/extra-files/persistent/etc/ssh/
  ├── ssh_host_ed25519_key
  └── ssh_host_rsa_key
  ```

3. Execute the simplified command in the nix-shell:
  ```bash
  nix-anywhere ${flake} ${host} /tmp/${host}/extra-files
  ```

4. After the host boots, connect as the configured user and replace the initial
  password from the configuration:
  ```bash
  ssh ${username}@<ip-address>
  ```

  To store the password persistently, generate a password hash and write it to
  `/persistent/passwd`:
  ```bash
  mkpasswd -m yescrypt "${password}" | sudo tee /persistent/passwd >/dev/null
  ```

  Then configure `hashedPasswordFile = "/persistent/passwd";` for the user and
  redeploy the host. Remove `initialPassword` before the redeployment.

5. Redeploy the host:
  ```bash
  deploy ${flake}
  ```

Based on [nixos-anywhere](https://github.com/nix-community/nixos-anywhere/blob/main/docs/howtos/no-os.md#installing-on-a-machine-with-no-operating-system).

## Existing hosts

Use deploy-rs
```bash
deploy ${flake}
```

## Author

Created by [Breno Salles](https://brenosalles.com).

## License

This repository is licensed under [GPL-3.0](./LICENSE).
