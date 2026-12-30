terraform {
  required_version = ">= 1.9"

  required_providers {
    unifi = {
      source  = "ubiquiti-community/unifi"
      version = "~> 0.70"
    }
  }

  # Endpoint and credentials are supplied via `just unifi-*` from SOPS
  # (secrets/tofu.sops.yaml) so no account IDs or secrets live in HCL.
  backend "s3" {
    bucket                      = "home-ops-remote-state"
    key                         = "unifi/terraform.tfstate"
    region                      = "auto"
    skip_credentials_validation = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_s3_checksum            = true
    use_path_style              = true
  }
}

provider "unifi" {
  # UNIFI_API and UNIFI_API_KEY are injected from SOPS via `just unifi-*`
  allow_insecure = true
}
