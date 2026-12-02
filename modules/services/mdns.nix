_:

# Lets hosts reach each other as <host>.local (see docs/security.md#ssh).
{
  # systemd already defaults to this; stated so the firewall rule below has a reason to exist.
  services.resolved.settings.Resolve.MulticastDNS = true;

  networking.firewall.allowedUDPPorts = [ 5353 ];
}
