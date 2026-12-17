# Standalone COSMIC applet bundle

Install the applet bundle into an existing COSMIC session:

```sh
nix profile install 'github:codyconfer/sauce.nix?dir=packages/cosmic'
```

From a checkout, use `nix profile install path:./packages/cosmic`. To install
one applet, append its attribute (for example `#caffeine-applet`). The flake
supports `x86_64-linux` and `aarch64-linux` and does not install COSMIC itself,
change panel layouts, or automatically enable applets. If you already use
.sauce's COSMIC profile, you don't need a second copy.

`applets.nix` lists the packages selected by both the bundle and Home Manager.
Forecast comes from nixpkgs; the other applets use the pinned definitions in
`default.nix` and `sources.json`. The standalone flake locks nixpkgs separately.

## Verification and updates

CI evaluates this flake on both architectures without compiling the applets.
To build the full bundle or an individual applet, run locally from the root:

```sh
nix flake check --no-build --all-systems path:./packages/cosmic
nix build --no-link path:./packages/cosmic#default
nix build --no-link path:./packages/cosmic#caffeine-applet
nix build --no-link path:.#checks.x86_64-linux.configuration
```

When updating a local applet, review its upstream commit and `Cargo.lock`,
update the source revision, version, and hash in `sources.json`, and recompute
the `cargoHash`. Build the applet and verify its executable, desktop entry,
icons, and metadata. Flake evaluation alone does not compile the applets.
