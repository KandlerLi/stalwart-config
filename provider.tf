# Ambient auth: the local aws login session.
provider "aws" {
  region = "eu-central-1"
}

# scripts/roll-out.sh port-forwards the private Service here; never the public hostname Authelia guards.
provider "stalwart" {
  endpoint = "http://127.0.0.1:18083"
  token    = local.stalwart["stalwart_api_token"]
}
