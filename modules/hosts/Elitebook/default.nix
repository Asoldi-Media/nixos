{ self, inputs, ... }:
{
  flake.nixosConfigurations.Elitebook = inputs.nixpkgs.lib.nixosSystem {
    modules = [
      self.nixosModules.default
      self.nixosModules.disko # fresh install with the shared disko layout (2026-12-01)
      self.nixosModules.hardware
      # HP EliteBook x360 1040 G5 (i5-8250U, 8 GB), the owner's travel / day-to-day laptop,
      # Tailscale name nix8-daytoday. Not a worker: it sleeps on lid close, no Docker,
      # and keeps no data (screen only, see the owner's "where things live" rule).
      (
        { ... }:
        {
          networking.hostName = "Elitebook";
          # Reach this laptop from my other devices (Tailscale SSH), like the workers.
          services.tailscale = {
            enable = true;
            openFirewall = true;
          };
          networking.firewall.trustedInterfaces = [ "tailscale0" ];
        }
      )
    ];
  };
}
