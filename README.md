[![verify-pr](https://github.com/codyconfer/sauce.nix/actions/workflows/verify-pr.yml/badge.svg)](https://github.com/codyconfer/sauce.nix/actions/workflows/verify-pr.yml)

# .sauce Nix configuration

This repository describes a Linux setup managed with NixOS and Home Manager. It does not install Nix, repartition disks, or switch the running system on its own. Use Nix 2.26 or newer for the root flake's relative flake inputs.

## Layout

- `profiles/`: reusable roles, desktops, and optional capabilities.
- `modules/`, `lib/catalog.nix`: NixOS and Home Manager integration, plus package definitions.
- `dotfiles/`: maintained copies of user configuration.

`machines/vanir.nix` records the committed profile, driver, and preference selections and is exported as `nixosModules.vanir`. It uses the workstation's default Sway session. Disk identifiers, mounts, bootloader settings, and installation state versions stay local to each machine.

## Minimal install, then profiles

Install NixOS from the official minimal ISO. Keep the generated `/etc/nixos/configuration.nix` and `hardware-configuration.nix` on that machine. They define its disks, bootloader, hardware, hostname, accounts, and state version; do not copy them into this repository.

Once the headless installation has booted, enable `nix-command` and `flakes`, then create a machine-local `/etc/nixos/flake.nix`. Replace the repository path and user in this example:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    sauce.url = "path:/absolute/path/to/sauce.nix";
    sauce.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { nixpkgs, sauce, ... }: {
    nixosConfigurations.local = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux"; # or aarch64-linux
      modules = [
        ./configuration.nix
        sauce.nixosModules.default
        sauce.nixosModules.profiles.headless
        {
          sauce.system.user = "your-user";
          sauce.system.homeStateVersion = "25.11";
        }
      ];
    };
  };
}
```

The generated configuration normally imports the local hardware configuration. Keep that import, use your existing login user, and retain its authentication. Set the Home Manager state version the first time you use it and leave it unchanged afterward. Keep the installed system's `system.stateVersion` as well.

```sh
cd /etc/nixos
sudo nixos-rebuild build --flake .#local
# Review changes and keep console/recovery access before switching.
sudo nixos-rebuild switch --flake .#local
```

Use `headless` on a machine without a desktop. For a desktop, use `workstation` instead and add `sauce.nixosModules.profiles.gnome` or another desktop profile if needed. Add capability profiles such as `devbox` separately. Before enabling `headless/devbox` (development services) or `headless/ssh` (SSH access), provision the credentials described below; both profiles configure the tailnet firewall. Keep hardware-specific options and Secure Boot settings local to the machine. Run `nix flake update` to update the local lockfile explicitly.

### Vanir selections

To use the committed Vanir selections, replace `sauce.nixosModules.default`, the individual profile entries, and the inline `sauce.system` settings in the example above with:

```nix
sauce.nixosModules.vanir
```

Keep `./configuration.nix` in the module list, along with its hardware import, storage, bootloader, account authentication, and `system.stateVersion`. Remove any conflicting preference settings from that local file, such as an old `networking.hostName = "nixos"`. Vanir sets the hostname to `vanir` and the timezone to Denver.

Vanir enables headless SSH but not devbox. Before switching, provision any additional SSH keys you need as described below. SSH password authentication is disabled.

### Odin selections

Use `sauce.nixosModules.odin` instead of `sauce.nixosModules.vanir` for Odin. `machines/odin.nix` uses the same profiles, Sway and COSMIC desktops, Alacritty, `codyconfer` user, and Denver timezone as Vanir. It sets the hostname to `odin` and enables the proprietary NVIDIA driver, including Sway's `--unsupported-gpu` opt-in.

Both machines enable Intel modesetting, the Intel VA-API media driver, and the oneVPL runtime. The shared module also enables non-free package support. Odin keeps Vanir's Intel KVM module; change it locally if the CPU is AMD. Keep GPU driver overrides and any PRIME bus IDs machine-local.

Odin uses `/srv/sync` and `/srv/sync/downloads`. Its authenticated Resilio web UI on port 9000 is reachable remotely only through Tailscale; use the host's tailnet address instead of its Wi-Fi or LAN address.

Before switching Odin, create `/var/lib/sauce/secrets/resilio-webui.env`, owned by root with mode 0600. It must contain `RESILIO_WEBUI_LOGIN` and `RESILIO_WEBUI_PASSWORD_HASH` with a Resilio-compatible hash. The service will not start if the file or either value is missing. Keep these credentials out of Nix.

Odin's code-server environment file uses the persistent `/var/lib/sauce/secrets/code-server.env`. Provision it with the format and permissions described below, not under `/run/secrets`.

The `headless/ssh` and `headless/devbox` profiles are separate. The first enables SSH; the second enables code-server and its Caddy proxy. Both are restricted to Tailscale. Before switching, provision Tailscale, SSH keys, and code-server credentials as described below. Keep storage, bootloader, authentication, and installed state versions local, as with Vanir.

### Tyr selections

Use `sauce.nixosModules.tyr` for Tyr. `machines/tyr.nix` starts from Vanir's selections: Sway and COSMIC, Alacritty, the `codyconfer` user, Denver timezone, Intel KVM and graphics, and the proprietary NVIDIA driver, including Sway's `--unsupported-gpu` opt-in. It sets the hostname to `tyr` and adds the Grafana Labs work profile and Plymouth theme from `flakes/grafana-labs`.

Tyr does not enable the `headless/ssh`, `resilio`, or `workflows/gaming` profiles, but Tailscale remains enabled. It imports the standalone [Grafana Labs flake](flakes/grafana-labs/README.md) for Fleet Orbit, Fleet Desktop, and Kolide-backed Okta Device Trust. Provision both enrollment files listed there before switching. The separate Okta Verify app is not included.

Adjust the hardware selections locally if Tyr differs from this baseline. As with Vanir, keep storage, bootloader, account authentication, and installed state versions local.

### Yggdrasil guest profiles

The named NixOS modules below match the guest inventory in [`.yggdrasil`](https://github.com/codyconfer/.yggdrasil/tree/73f651b703286b8b2fced7ea92ea905c4ca784d0). The IDs are checked-in examples, not a query of a running Proxmox host.

| Profile (`sauce.nixosModules.<name>`) | Guest | NixOS role |
| --- | --- | --- |
| `bifrost` | QEMU VM 100 | QEMU guest agent, Tailscale, code-server on TCP 8080, dev toolchains |
| `helheim` | LXC 200 | k3s server, with Traefik and ServiceLB disabled for the external ingress and MetalLB setup |
| `ratatoskr-1` | LXC 201 | k3s agent; media and GPU devices are attached by Proxmox |
| `ratatoskr-2` | LXC 202 | k3s agent |
| `thor` | LXC 310 | Resilio Sync, authenticated web UI on TCP 8888, Tailscale; requires `/srv/media` to be mounted |
| `heimdall` | LXC 320 | nginx reverse-proxy base and Tailscale; routes, TLS, DNS and tunnel config are local |

In the machine-local flake above, replace the Sauce base module, the headless profile and the inline `sauce.system` settings with the named guest module. These profiles don't enable the Sauce desktop or Home Manager. Keep the guest's `system.stateVersion`, login keys, and firewall rules local. For Bifrost, keep the generated hardware, disks, bootloader and network configuration. For the LXCs, let Proxmox set IPs and gateways; use the same guest name in Proxmox and NixOS. From a local `nixosConfigurations.<name>` that imports an LXC profile, build a new container template with `nix build .#nixosConfigurations.<name>.config.system.build.tarball`. Don't import a VM's hardware configuration into an LXC.

Before activation:

- **Bifrost:** Install the login SSH key before opening SSH. For code-server, create `/var/lib/sauce/secrets/bifrost-code-server.env` (root-owned, mode `0600`) with `HASHED_PASSWORD` set to a code-server-compatible Argon2 hash. Allow TCP 8080 only from trusted sources such as Heimdall; the profile doesn't open it.
- **k3s:** Set `services.k3s.serverAddr` on each agent to Helheim's stable `https://…:6443` endpoint. Put the cluster's agent join token in `/var/lib/sauce/secrets/k3s-agent-token` (root-owned, mode `0600`) on each agent. Match the existing cluster's k3s version and network policy before joining. Keep Proxmox container privileges, nesting, and required host kernel support in Proxmox; the profiles don't change those settings. Reattach the Helheim data volumes and the read-only `/srv/media` mounts on Helheim and Ratatoskr-1 before restoring workloads; Ratatoskr-1 also needs its render devices. Kubernetes app manifests and observability remain separate from these profiles.
- **Thor:** Reattach `/srv/media` read-write and restore the Resilio identity and license from its persisted state before starting the daemon. Verify that the NixOS `rslsync` UID/GID has access to `/srv/media/sync`; preserve read-only access for the k3s consumers. Set `RESILIO_WEBUI_LOGIN` and `RESILIO_WEBUI_PASSWORD_HASH` in `/var/lib/sauce/secrets/resilio-webui.env` (root-owned, mode `0600`). Restrict TCP 8888 and the TCP/UDP peer port 55555 to the sources that need them.
- **Heimdall:** Define `services.nginx.virtualHosts` locally using the upstream `proxy.conf.example` route inventory. Supply runtime TLS certs/keys and open ingress only after reviewing the routes. Configure split-horizon DNS, ACME renewal and any Cloudflare Tunnel/Access policies separately; importing the module doesn't publish anything.
- **Tailscale:** Enroll Bifrost, Thor and Heimdall separately. Pass `/dev/net/tun` into the LXCs from Proxmox if using kernel-mode Tailscale.

The existing Debian and Alpine guests cannot switch to these profiles in place. Build first, then test a separate NixOS VM or LXC with a different identity and without production writable mounts. Confirm console access, networking, storage and service health before moving workloads. No Proxmox provisioning scripts are changed by these modules.

## Home Manager

Standalone Home Manager users can import `sauce.homeManagerModules.default` and compatible profiles in their own Home Manager flake. For Sway, use `sauce.homeManagerModules.profiles.sway`, not `sauce.nixosModules.profiles.sway`, and enable Sauce with `sauce.enable = true`. Set `home.username`, `home.homeDirectory`, and `home.stateVersion` locally. Back up any conflicting files before activation. Standalone Home Manager manages user files and packages; system services and hardware remain the host OS's responsibility.

To use only the leaf modules, add flake inputs pointing at `flakes/editor` and `flakes/sway` (for example, `github:<owner>/<repo>?dir=flakes/editor`). Import `editor.homeManagerModules.default` for Neovim and `sway.homeManagerModules.profile` for Sway. Both work in plain Home Manager without the root Sauce module. The standalone Sway profile defaults to Alacritty; set `sauceSway.terminal = "foot"` to use Foot, or append local Sway settings with `sauceSway.extraConfig`. Start the session under UWSM; the host must provide the session registration, `swaylock` PAM configuration, and portal backends. Run `home-manager build` before switching.

## Desktop and selections

The COSMIC profile enables the desktop and manages three custom shortcuts: Super+Enter opens a terminal, Super+Backspace closes the focused window, and Super+N minimizes it. Locking and idle behavior are left to COSMIC's native session settings; the Sway power daemon does not run in COSMIC. Sway-specific dotfiles and their Home Manager wiring live with `flakes/sway`; the root Home Manager module activates them when Sway is selected. The standalone `flakes/editor` flake contains the Neovim configuration and Home Manager module, which the root module includes when `sauce.tools` selects `nvim`.

For non-server roles that select COSMIC, Home Manager also installs the packages listed in `flakes/cosmic/applets.nix`. You can install that same selection separately with the [standalone COSMIC flake](flakes/cosmic/README.md). Neither changes panel layouts or enables applets automatically.

Machine roles (`workstation`, `server`) are separate from desktop sessions. Built-in workstation configurations default to Sway under UWSM. KDE, GNOME, and COSMIC use their native Ly sessions when selected alongside Sway. Combine session profiles as needed.

Sway uses its configured terminal, Fuzzel, Waybar styling, Mod-key/workspace/launch/lock workflows, and power controls. Weather and night-light features that use location are disabled until both coordinates are set in the local host configuration.

In Bash and Zsh, `update` first runs `pi update --extensions` when Pi is installed, then pulls the sauce repository (`SAUCE_REPO`, default `~/sauce.nix`), updates the NixOS flake inputs (`SAUCE_NIX_FLAKE`, default `/etc/nixos`), and builds and switches the selected host. `SAUCE_NIX_HOST` defaults to the machine hostname. Arguments are forwarded to `nixos-rebuild switch`. After a successful switch, `update` refreshes installed Flatpaks and runs `fwupdmgr refresh` and `fwupdmgr update` when those tools are installed. Firmware updates may ask for confirmation, but `update` never reboots. Reboot manually if an update requires it. The lock file is updated locally. `sauce` only builds and switches. These defaults do not use the legacy `~/.sauce` path.

Selection lists (`tools`, `guiApps`, `media`, `flatpaks`, `emulators`) use keys from `lib/catalog.nix`. Use `extraPackages` and `packageOverrides` to add or replace packages.

The `sauce.nixosModules.profiles.workflows.default` profile supplies Firefox, Sway, Alacritty, Obsidian, Typora, LibreOffice, Slack, Easy Effects, Zen, and common media players/FFmpeg. It also installs balenaEtcher on x86_64 Linux, using the official release and the normal polkit authorization prompt for writing to drives. The `sauce.nixosModules.profiles.workflows.dev` profile supplies SourceGit, VS Code, Zed, Docker, Podman Desktop, Ghidra, and LM Studio. The `sauce.nixosModules.profiles.workflows.radio` profile supplies SDR++, Gqrx, qdmr, and Chirp. The `sauce.nixosModules.profiles.workflows.video` profile supplies OBS Studio, Kdenlive, and Shotcut, plus DaVinci Resolve on x86_64 Linux. The `sauce.nixosModules.profiles.workflows.music` profile supplies Sonic Pi, REAPER, Neural Amp Modeler (`nam`), Guitarix, Ardour, LMMS, Zrythm, Qtractor, Helio, and BYOD on x86_64 Linux. The `sauce.nixosModules.profiles.workflows.photo` profile supplies GIMP with PhotoGIMP and digiKam.

The `headless.remote-vnc` profile adds WayVNC for serving VNC from wlroots-based Wayland compositors such as Sway; it does not enable or configure a service. The default workflow includes Remmina as a Wayland-capable VNC client. Built-in workstation machines import their standard workflows. The server role suppresses GUI, emulator, and Flatpak selections, even if they are set.

NixOS workstations default to the NixOS Plymouth theme; other roles default to no theme. Tyr selects the Grafana Labs Plymouth theme supplied by `flakes/grafana-labs`. When Plymouth is enabled, `sauce.system.plymouthScale` sets the device scale in both the initrd and installed system. It defaults to `1`; Vanir sets it to `2`. Rebuild NixOS and reboot to see the new scale at startup.

Workflow profiles and custom package definitions live in the standalone `flakes/workflows` flake. The root flake re-exports profiles under `sauce.nixosModules.profiles.workflows`; package outputs are available as `workflows.packages.x86_64-linux.<name>` (`balena-etcher`, `bitwarden`, `byod`, `loglit`, and `photogimp`). The standalone `flakes/audio` flake owns the desktop/workstation NixOS audio module, and `flakes/headless` owns the SSH/devbox service implementation; the root module composes these automatically to preserve existing behavior. PhotoGIMP activation is included by the Home Manager photo workflow rather than the shared Home Manager base module.

Add capability profiles only when you need them. Tailscale defaults on for `headless/ssh` and `headless/devbox`. Resilio Sync is opt-in via `sauce.nixosModules.profiles.resilio`. Odin includes it and keeps its authenticated Web UI; the profile by itself enables the Web UI.

The standalone `flakes/personal` flake exports the personal profile; the root flake re-exports it as `sauce.nixosModules.profiles.personal`. It configures Signal's Flatpak to store its local database key in the keyring with `SIGNAL_PASSWORD_STORE=gnome-libsecret`, using a per-app user override. COSMIC and GNOME on NixOS already enable GNOME Keyring. Other setups need an unlocked Secret Service provider.

Flathub labels encrypted backends experimental and warns that data loss is possible. Before activation, quit Signal and back up `~/.var/app/org.signal.Signal`. Keep the keyring too; without it, the database may become unreadable. Restart Signal after activation. If `~/.local/share/flatpak/overrides/org.signal.Signal` already exists, merge any needed overrides into the profile and move the file aside before Home Manager activation. This protects the database key, not other local files or an unlocked session.

### Workstation audio, Bluetooth microphones, and MIDI

NixOS workstations enable Bluetooth with Blueman for pairing, PipeWire's ALSA/PulseAudio/JACK interfaces, and RTKit. When an app starts recording, WirePlumber switches compatible Bluetooth headsets to HFP/HSP microphone mode. It enables mSBC wideband speech when supported. Pair and trust the headset in your desktop Bluetooth settings or with `blueman-manager`, then select its microphone in the recording app. Headset mode can reduce playback quality. For low-latency recording, use a wired or USB audio interface instead of Bluetooth.

In native Linux REAPER, select **JACK** (through PipeWire) or **ALSA**, not ASIO. Windows ASIO drivers and WineASIO are not installed. Set the buffer in the DAW for your interface; no globally forced low-latency buffer is imposed.

The system loads ALSA sequencer/raw MIDI modules, and WirePlumber bridges ALSA MIDI ports into PipeWire, including JACK clients. USB class-compliant audio/MIDI devices use Linux's built-in drivers; vendor-only Windows drivers are unsupported. Enable MIDI inputs in REAPER's preferences. Use `qpwgraph` for routing and `aconnect -l` or `aseqdump -l` (from `alsa-utils`) to list MIDI ports.

Rebuild NixOS and reboot to load the modules and restart the audio session. Standalone Home Manager cannot configure system drivers or Bluetooth; set those up on the host OS. Server roles do not receive these additions.

### Radio workflow and RTL-SDR

The radio workflow installs SDR++ (`sdrpp`), Gqrx (`gqrx`), and qdmr (`qdmr`). Chirp comes as a Flatpak. NixOS workstations also enable `hardware.rtl-sdr`, which installs the RTL-SDR library and tools, adds USB udev rules, and blacklists conflicting DVB TV kernel modules. The managed user joins `plugdev` for unprivileged device access.

After rebuilding NixOS and rebooting, reconnect the dongle and run `rtl_test` (Ctrl+C to stop). Then choose an RTL-SDR source in SDR++ or Gqrx. Do not run receivers as root; only one program can access the dongle at a time.

Standalone Home Manager installs only the GUIs. Configure RTL-SDR permissions and the conflicting DVB driver on the host OS. This setup dedicates compatible dongles to SDR instead of DVB TV reception. To opt out on a NixOS workstation, set `hardware.rtl-sdr.enable = false;`. Server roles do not enable device support by default.

### Personal video and image editing

The personal profile also installs GIMP (`gimp`). DaVinci Resolve needs compatible GPU drivers and OpenCL support.

GIMP receives the pinned [PhotoGIMP](https://github.com/Diolinux/PhotoGIMP) Photoshop-style layout, shortcuts, splash screen, and UI adjustments. Close GIMP before the first activation. Before copying the patch, the activation backs up existing settings beside `~/.config/GIMP/<major.minor>` in a `*.photogimp-backup.*` directory. Settings remain writable, and a `.sauce-photogimp-initialized` marker keeps later activations from overwriting your customizations. Custom XDG config locations are respected. The patch is applied only when the photo workflow selects GIMP on a non-server role.

To restore the old settings, close GIMP, move the patched version directory aside, and restore its backup. Remove `"gimp"` from the selection first so activation does not reapply the patch.

### Bitwarden system authentication

The default Bitwarden package uses a grayscale Linux tray icon in all desktops, including Sway and COSMIC. The launcher and window icons are unchanged. `flakes/workflows/packages/bitwarden.nix` builds a separate tray asset; a custom `sauce.packageOverrides.bitwarden` takes precedence. Rebuild and fully quit and reopen Bitwarden to apply the change. This source override may require a local Bitwarden build instead of the upstream binary cache.

On NixOS, selecting `"bitwarden"` in `sauce.guiApps` (as the personal profile does) also installs the desktop package system-wide to register its bundled polkit policy, and enables polkit. The configured Sway session starts a polkit agent. KDE, GNOME, and COSMIC provide their own. Custom sessions need a running authentication agent. No passwordless polkit authorization is added.

Standalone Home Manager users must arrange the system policy and agent themselves. After rebuilding, follow [Bitwarden's biometric setup](https://bitwarden.com/help/biometrics/):

1. Open Bitwarden, log in, and go to **File → Settings → Security**.
2. Enable **Unlock with system authentication** and confirm the authentication prompt.
3. For browser unlock, enable **Allow browser integration** in the desktop app if your version requires it. Keep the app running and logged in, then enable **Settings → Account security → Unlock with biometrics** in the extension. Allow communication with native applications when prompted. Chromium browsers may also need **Allow access to file URLs** in their extension settings.

These settings are per-account and must be enabled interactively; Nix does not manage vault state or credentials. After restarting the app, unlock first with your master password or PIN before using system authentication. For fingerprint authentication on supported hardware, set `sauce.system.fingerprint = true;` in the machine-local NixOS configuration and enroll with `fprintd-enroll`. Otherwise, polkit uses the system's configured authentication method.

The `headless/ssh` profile enables SSH access only. The `headless/devbox` profile independently enables Firewalld and Caddy-proxied browser-based code-server. Firewalld drops inbound traffic by default and permits only the selected services on `tailscale0`. Configure Tailscale ACLs too. Caddy binds to the resolved Tailscale IPv4 address and proxies to code-server on loopback.

Code-server requires a password supplied through a runtime environment file. It runs as the unprivileged `sauce-code-server` system account with a private home at `/var/lib/sauce-code-server`. The login user's home is not available to the service. For existing setups, migrate only the projects or settings you want the service to access into its new home and give the service account ownership of those copies; do not add it to privileged groups. SSH accepts keys only; root login and keyboard-interactive authentication are disabled. JetBrains Gateway starts its backend over SSH. VS Code Tunnel is omitted because its Microsoft relay is not restricted to the tailnet.

Devbox machines with `"lmstudio"` in `sauce.guiApps` also expose `http://<tailscale-ip>:1234` through Caddy. It forwards all API paths, including `/v1` and `/api/v1`, to `127.0.0.1:1234` with streaming enabled. Start LM Studio's local server on port 1234 and leave **Serve on Local Network** disabled so it listens only on loopback. Caddy does not start LM Studio or add API authentication. Restrict port 1234 with Tailscale ACLs and enable LM Studio API authentication if needed.

Set `sauce.system.devbox.lmstudio.enable = false;` to disable the proxy, or `true` to opt in on another devbox machine. Pi uses the local loopback URL by default. Remote clients can use `http://<tailscale-ip>:1234/v1` for the OpenAI-compatible API. Rebuild the NixOS configuration to apply the changes.

### Strata inference on Odin

Odin runs the pinned Strata CUDA 13 container with NVIDIA CDI. Verify `nvidia-smi` reports an RTX GPU and driver 580 or newer. Disable Strata desktop LAN sharing if it already occupies port `8792`. Docker publishes the backend only on `127.0.0.1:8792`; Caddy exposes only the health and inference endpoints through the existing Tailscale listener. Restrict access to Odin’s port 80 with Tailscale ACLs. Inference requests also require the Strata API key.

Before switching, provision a random API key through your secret manager as a single line in `/var/lib/sauce/secrets/strata-api-key` (owned by `root`, mode `0600`; `openssl rand -hex 24` generates a suitable key). The service skips startup if the file is missing or empty. The key is mounted read-only, not stored in the Nix store. After replacing the file, restart `docker-strata.service` so the container reads the new key.

On first start, Strata downloads and prepares the Qwen `IQ3_XXS` model in the persistent Docker volume `strata-data`. Watch progress with `sudo journalctl -fu docker-strata.service`. From an authorized tailnet peer, use `http://odin/strata/v1` as the OpenAI-compatible base URL (or replace `odin` with its Tailscale IP), and send `Authorization: Bearer <key>` to `/strata/v1/models` to verify access. `/strata/health` does not require a key. Code-server remains at `/`.

### Provision SSH and devbox access before switching

Enroll Tailscale and restrict SSH and HTTP with tailnet ACLs. Through the console or an existing administrative session, provision your SSH **public** key:

```sh
sudo install -d -m 0755 /etc/ssh/sauce-authorized-keys
sudo install -m 0644 /path/to/your-key.pub /etc/ssh/sauce-authorized-keys/codyconfer
```

The login user must be able to read the directory and public key, but only root may write to them. Change `sauce.system.ssh.authorizedKeysFile` to move this runtime location (`%u` expands to the login name). Existing `~/.ssh/authorized_keys` and declarative NixOS public keys continue to work. The reusable SSH profile grants no keys; the committed Odin and Vanir modules explicitly retain their existing keys. On other hosts that relied on the old defaults, provision a replacement key before switching. Keep console access until you have tested SSH.

Using your secret manager, provision `/run/secrets/sauce-code-server.env` with mode `0600` and root ownership. Set `HASHED_PASSWORD` to a code-server-compatible Argon2 hash, preferably, or set `PASSWORD` to a strong password. Use systemd EnvironmentFile syntax and set only one of them. The file is required; an empty file causes the service to fail closed. Set `sauce.system.devbox.codeServerEnvironmentFile` to use another path.

Do not use a Nix path literal or `builtins.readFile` for credentials. `/run` is volatile, so arrange to provision the file on every boot before the service starts.

After provisioning, restart `code-server.service`. Check that an unauthenticated browser reaches the login page and that SSH cannot be reached from outside the tailnet. SSH password login remains disabled. The HTTP connection relies on WireGuard encryption; do not expose the proxy outside the tailnet.

## Maintenance and recovery

Weekly garbage collection removes unreferenced store paths and generations older than 30 days. Current profiles and their closures remain rooted. Automatic store optimisation is also enabled. Garbage collection may remove older rollback generations, so pin any generation you expect to need with a GC root. Override `nix.gc` or `nix.optimise`, or set `sauce.system.maintenance.enable = false` to opt out of these defaults.

Backups are opt-in. They are not enabled until you configure a destination:

```nix
sauce.system.backup = {
  enable = true;
  repository = "sftp:backup@backup-host:/backups/my-machine";
  passwordFile = "/run/secrets/sauce-restic-password";
  # Optional remote-provider credentials, provisioned at runtime:
  # environmentFile = "/run/secrets/sauce-restic.env";
  paths = [ "/home/codyconfer" "/path/to/sauce.nix" ];
  # For a local disk, declare its fileSystems mount, then require that mount:
  # repository = "/mnt/backup/restic";
  # requiresMountsFor = [ "/mnt/backup" ];
};
```

Keep the password and credential files root-owned, mode `0600`, outside the Nix store. Store the repository password separately for disaster recovery. For SFTP, also provision root's SSH credentials and a verified known-host entry.

Backups run daily around 02:00, with up to one hour of jitter, and catch up after missed runs. The repository initializes on first use. Retention keeps 7 daily, 5 weekly, and 12 monthly snapshots. Each run checks metadata and reads a random 10% of stored data. By default, the backup includes the managed user's home and `/etc/nixos`; change the paths to match the actual configuration location.

A live file backup is not an application-consistent database snapshot. Configure service-specific dumps or hooks if needed. Before relying on backups, complete and inspect a full restore drill:

```sh
sudo systemctl start restic-backups-sauce.service
sudo journalctl -u restic-backups-sauce.service
sudo restic-sauce snapshots
sudo restic-sauce check --read-data
sudo restic-sauce restore latest --target /var/tmp/sauce-restore
# Inspect/compare restored files; do not restore over the live home blindly.
```

Repeat full checks and restore drills regularly. Inspect failed backup units and set up notifications or monitoring for your environment. Keep an offline or off-site copy and recovery media; a NixOS rollback is not a data backup.

## Validation and CI

```sh
nix fmt --max-jobs 0 --no-update-lock-file -- --check $(git ls-files '*.nix')
nix flake check --no-build --all-systems --no-update-lock-file
```

CI checks formatting and evaluates the flakes without building or running the regression checks. After cloning, install the local Nix formatter hook with `pre-commit install`. It runs `nix fmt` on staged `.nix` files. Run it across the repository with `pre-commit run --all-files`.

To run the NixOS configuration and VM checks locally:

```sh
nix build .#checks.x86_64-linux.nixos-configuration
nix build -L .#checks.x86_64-linux.nixos-smoke
```

The VM test checks runtime credentials, SSH key login, code-server authentication, tailnet-only firewall access, and encrypted backup and restore. It simulates tailnet ingress with network namespaces, but does not test actual Tailscale enrollment or ACLs, graphical unlocking, or physical hardware. Profile combinations are evaluated without physical host definitions. The VM test requires KVM. Test locking and unlocking in each real desktop session before deployment.

## Dotfiles and security

The port includes shell helpers, tmux, GPG-agent, Neovim, Waybar, Foot, Fuzzel, Mako, Sway, clipboard, lock and power tools, and selected package and service integrations. Fuzzel and cliphist replace zofi; swayr replaces exposway and swaycycle; brightnessctl replaces lumactl and swaydim. The replacements preserve workflows, though their behavior may differ from the source-built tools.

- `nvm` loads pinned upstream nvm in Bash and Zsh, with Node versions stored in `~/.nvm`. After switching, open a new shell and run `nvm install --lts`. Previously installed fnm Node versions are not migrated. On NixOS, downloaded Node binaries rely on `sauce.system.nixLd` (enabled by default).
- Flatpak selections install additively through `sauce-flatpaks`; removing a selection does not uninstall its app.
- `sauce-pi-extensions` runs explicitly; activation does not fetch extensions. Pi MCP settings must contain no secrets.
- ClamAV scans are report-only. Docker group membership is root-equivalent. Selecting the `k3s` tool installs the CLI only. Set `sauce.system.k3s.enable = true` to run the NixOS service, and configure `services.k3s` for your cluster.
- Authentication, Tailscale enrollment, Resilio peers, and other runtime credentials are not automated. Nix store contents may be world-readable and are not a secret store; pushed files are public. Never put keys, tokens, passwords, or private identifiers in Nix options or committed dotfiles. Use runtime secret files or a secret manager.
