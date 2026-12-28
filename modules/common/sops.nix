{
  ...
}:

{
  sops = {
    # Decrypt secrets using the host's ed25519 SSH host key (no separate age keyfile needed)
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    gnupg.sshKeyPaths = [ ];
  };
}
