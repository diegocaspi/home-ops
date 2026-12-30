terraform {
  required_version = ">= 1.9"

  required_providers {
    truenas = {
      source  = "truenas/truenas"
      version = "~> 1.12"
    }
  }

  # Endpoint and credentials are supplied via `just truenas-*` from SOPS
  # (secrets/tofu.sops.yaml) so no account IDs or secrets live in HCL.
  backend "s3" {
    bucket                      = "home-ops-remote-state"
    key                         = "truenas/terraform.tfstate"
    region                      = "auto"
    skip_credentials_validation = true
    skip_region_validation      = true
    skip_requesting_account_id  = true
    skip_metadata_api_check     = true
    skip_s3_checksum            = true
    use_path_style              = true
  }
}

provider "truenas" {
  # Endpoint and API key come from TRUENAS_ENDPOINT and TRUENAS_API_KEY env vars
  insecure = true
}
