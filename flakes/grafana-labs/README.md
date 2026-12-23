# Grafana Labs device trust for NixOS

Import this module on authorized **x86_64-linux** Grafana Labs devices. It
configures Fleet Orbit and Fleet Desktop, plus the Kolide launcher (1Password
Device Trust) used by the organization's Okta policy. The policy and enrollment
are managed by IT; the separate Okta Verify/FastPass app is not included. The
`work-profile` module also selects the AWS, Azure, Google Cloud, Grafana (`gcx`),
and Claude Code tools; Codex; and Zoom for Grafana Labs workstations.

The .sauce Tyr module already imports it. To use it in a different NixOS flake,
add an input and import the module alongside your host's existing modules:

```nix
inputs.grafana-labs = {
  url = "github:codyconfer/sauce.nix?dir=flakes/grafana-labs";
  inputs.nixpkgs.follows = "nixpkgs";
};
# In your nixosSystem modules list:
# grafana-labs.nixosModules.default
# Optional Grafana Labs workstation selections:
# grafana-labs.nixosModules.work-profile
# grafana-labs.nixosModules.plymouth-theme
```

Before switching, provision the following files, root-owned and mode `0600`:

| File | Contents |
| --- | --- |
| `/var/lib/sauce/secrets/fleet-enroll-secret` | Raw Fleet enrollment secret, not an `ORBIT_ENROLL_SECRET=` assignment |
| `/etc/kolide-k2/secret` | Grafana Labs Kolide enrollment secret |

The services skip startup if their respective files are absent. If you
provision them later, start `orbit.service` and `kolide-launcher.service` and
complete Device Trust registration via your organization's Okta sign-in.
Keep these credentials out of Nix and Git. Fleet enrollment uses
`https://grafanalabs.cloud.fleetdm.com`; Orbit manages its live binaries in
`/var/lib/orbit`, and the module only seeds an empty installation.

Run `nix flake check path:./flakes/grafana-labs` from the repository root to
build the two service units without enrolling a device.
