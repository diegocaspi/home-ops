{
  ...
}:

{
  # Run Rex in login-server mode over Tailscale Serve (HTTPS on the node's MagicDNS
  # name), authenticating Tailscale principals directly to their Linux account.
  services.rex.loginServer = {
    enable = true;
    accounts.diegocaspi.principals = [
      "tailscale:diegocaspi@github"
    ];
    tailscaleServe.enable = true;
  };
}
