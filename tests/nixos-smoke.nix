{ pkgs, sauceModule }:
pkgs.testers.runNixOSTest {
  name = "sauce-ssh-devbox-and-backup";
  node.pkgsReadOnly = false;
  nodes.machine = { lib, ... }: {
    imports = [
      sauceModule
      ../flakes/headless/default.nix
      ../flakes/headless/devbox.nix
      ../flakes/headless/ssh.nix
      ../flakes/headless/resilio-webui.nix
    ];
    system.stateVersion = "25.11";
    sauce.system = {
      user = "tester";
      tailscale = false;
      devbox.lmstudio.enable = true;
      fwupd = false;
      clamav.enable = false;
      backup = {
        enable = true;
        repository = "/var/lib/sauce-test-restic";
        paths = [ "/home/tester/backup-fixture" ];
      };
    };
    services.restic.backups.sauce.timerConfig = lib.mkForce null;
    environment.systemPackages = [
      pkgs.curl
      pkgs.iproute2
      pkgs.netcat-openbsd
      pkgs.util-linux
    ];
    virtualisation.memorySize = 2048;
    # Simulate an enrolled tailnet interface using a network namespace. The real
    # address-resolution script, Caddy, firewall, SSH and code-server still run.
    systemd.services.sauce-caddy-tailscale-address = {
      requires = lib.mkForce [ ];
      after = lib.mkForce [ ];
      wantedBy = lib.mkForce [ ];
      path = lib.mkForce [
        pkgs.coreutils
        (pkgs.writeShellScriptBin "tailscale" ''
          printf '%s\n' '100.64.0.1'
        '')
      ];
    };
    # Stand in for the user-started LM Studio server, bound only to loopback.
    systemd.services.lmstudio-fixture = {
      wantedBy = [ "multi-user.target" ];
      serviceConfig.ExecStart = "${pkgs.python3}/bin/python -m http.server 1234 --bind 127.0.0.1 --directory ${pkgs.writeTextDir "v1/models" ''{"object":"list","data":[]}''}";
    };
    systemd.services.caddy.wantedBy = lib.mkForce [ ];
    systemd.services.code-server.wantedBy = lib.mkForce [ ];
    systemd.services.resilio.wantedBy = lib.mkForce [ ];
    # Exercise the real launcher and firewall without starting the proprietary daemon.
    services.resilio.package = pkgs.writeShellScriptBin "rslsync" ''
      set -eu
      test "$1" = --nodaemon
      test "$2" = --config
      test "$(umask)" = 0002
      test "$(${pkgs.coreutils}/bin/stat -c '%U:%G %a' "$3")" = 'rslsync:rslsync 400'
      test -z "''${RESILIO_WEBUI_PASSWORD_HASH+x}"
      ${pkgs.jq}/bin/jq -e '.webui | .listen == "0.0.0.0:9000" and .login == "tester" and .password_hash == "fixture-hash"' "$3" >/dev/null
      exec ${pkgs.python3}/bin/python -m http.server 9000 --bind 0.0.0.0 --directory ${pkgs.emptyDirectory}
    '';
  };
  testScript = ''
    start_all()
    machine.wait_for_unit("multi-user.target")
    machine.wait_for_unit("firewalld.service")
    machine.wait_for_unit("sshd.service")

    with subtest("Runtime credentials are mandatory"):
        machine.fail("systemctl start code-server.service")
        machine.succeed("install -d -m 0700 /run/secrets; install -d -m 0755 /etc/ssh/sauce-authorized-keys")
        machine.succeed("touch /run/secrets/sauce-code-server.env; chmod 0600 /run/secrets/sauce-code-server.env")
        machine.succeed("systemctl reset-failed code-server.service")
        machine.fail("systemctl start code-server.service")
        machine.succeed("printf 'PASSWORD=test-password\\n' > /run/secrets/sauce-code-server.env")
        machine.succeed("systemctl reset-failed code-server.service; systemctl start code-server.service")
        machine.wait_for_open_port(8080)

    with subtest("Code-server has a private home and a separate identity"):
        machine.succeed("test \"$(stat -c '%U:%G %a' /var/lib/sauce-code-server)\" = 'sauce-code-server:sauce-code-server 700'")
        machine.succeed("test \"$(id -Gn sauce-code-server)\" = sauce-code-server")
        machine.succeed("install -m 0644 /dev/null /home/tester/code-server-isolation-fixture")
        machine.succeed("pid=$(systemctl show -p MainPID --value code-server.service); test \"$(stat -c %U /proc/$pid)\" = sauce-code-server; nsenter -t \"$pid\" -m -- test ! -e /home/tester/code-server-isolation-fixture")

    with subtest("Resilio receives a private authenticated runtime config"):
        machine.succeed("install -d -m 0700 /var/lib/sauce/secrets; install -m 0600 /dev/null /var/lib/sauce/secrets/resilio-webui.env")
        machine.succeed("printf 'RESILIO_WEBUI_LOGIN=tester\\nRESILIO_WEBUI_PASSWORD_HASH=fixture-hash\\n' > /var/lib/sauce/secrets/resilio-webui.env")
        machine.succeed("systemctl start resilio.service")
        machine.wait_for_open_port(9000)
        machine.succeed("test -z \"$(find /run/rslsync -name 'config.authenticated.*' -print)\"")

    with subtest("Only the simulated tailnet can reach SSH, devbox, and Resilio"):
        for namespace, interface, host, peer in [
            ("tailnet", "tailscale0", "100.64.0.1", "100.64.0.2"),
            ("untrusted", "lan0", "192.0.2.1", "192.0.2.2"),
        ]:
            machine.succeed(f"ip netns add {namespace}")
            machine.succeed(f"ip link add {interface} type veth peer name peer netns {namespace}")
            machine.succeed(f"ip addr add {host}/24 dev {interface}; ip link set {interface} up")
            machine.succeed(f"ip -n {namespace} addr add {peer}/24 dev peer; ip -n {namespace} link set peer up; ip -n {namespace} link set lo up")
        machine.succeed("firewall-cmd --reload; systemctl start caddy.service")
        machine.wait_for_open_port(80, addr="100.64.0.1")
        machine.wait_for_open_port(1234, addr="100.64.0.1")
        for port in [22, 80, 1234, 9000]:
            machine.succeed(f"ip netns exec tailnet nc -z -w 3 100.64.0.1 {port}")
            machine.fail(f"ip netns exec untrusted nc -z -w 3 192.0.2.1 {port}")
        machine.fail("ip netns exec tailnet nc -z -w 3 100.64.0.1 8080")

    with subtest("LM Studio API is proxied only through the tailnet"):
        machine.succeed("ip netns exec tailnet curl -fsS http://100.64.0.1:1234/v1/models | grep -q '\"object\":\"list\"'")
        machine.fail("ip netns exec untrusted nc -z -w 3 100.64.0.1 1234")

    with subtest("Browser access requires authentication"):
        machine.succeed("ip netns exec tailnet curl -s -o /dev/null -w '%{http_code}' http://100.64.0.1/ | grep -qx 302")
        machine.succeed("ip netns exec tailnet curl -fsS -c /tmp/code-cookies -d password=test-password http://100.64.0.1/login > /dev/null")
        machine.succeed("ip netns exec tailnet curl -s -b /tmp/code-cookies -o /dev/null -w '%{http_code}' http://100.64.0.1/ | grep -qx 200")

    with subtest("SSH uses runtime authorized keys"):
        machine.succeed("ssh-keygen -q -t ed25519 -N \"\" -f /tmp/test-key; cp /tmp/test-key.pub /etc/ssh/sauce-authorized-keys/tester; chmod 0644 /etc/ssh/sauce-authorized-keys/tester")
        machine.succeed("ip netns exec tailnet ssh -n -F /dev/null -i /tmp/test-key -o ConnectTimeout=10 -o ServerAliveInterval=5 -o ServerAliveCountMax=3 -o BatchMode=yes -o StrictHostKeyChecking=no tester@100.64.0.1 true")
        effective_sshd = machine.succeed("sshd -T -f /etc/ssh/sshd_config").lower().splitlines()
        assert "passwordauthentication no" in effective_sshd, effective_sshd
        assert "kbdinteractiveauthentication no" in effective_sshd, effective_sshd

    with subtest("Encrypted backup, repository check, and restore"):
        machine.succeed("printf 'test-only-restic-password\\n' > /run/secrets/sauce-restic-password; chmod 0600 /run/secrets/sauce-restic-password")
        machine.succeed("install -d /home/tester/backup-fixture; printf 'restore-me\\n' > /home/tester/backup-fixture/important.txt")
        machine.succeed("systemctl start restic-backups-sauce.service", timeout=120)
        machine.succeed("restic-sauce check --read-data", timeout=120)
        machine.succeed("rm /home/tester/backup-fixture/important.txt; restic-sauce restore latest --target /tmp/sauce-restore", timeout=120)
        machine.succeed("grep -qx restore-me /tmp/sauce-restore/home/tester/backup-fixture/important.txt")
  '';
}
