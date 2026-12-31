# stalwart-config

Split out of [`k3s-apps`](https://github.com/KandlerLi/k3s-apps)' `modules/stalwart_config`
so that k3s-apps holds no Terraform beyond what Argo CD can't deploy. The
objects were adopted from the admin UI with every live value mirrored (see
home-infra-docs' `stalwart-mail-server` runbook) and imported here on
2026-11-14 without recreating anything (stalwart-config#1).

## Apply

Applied locally only, since 2026-12-31: Stalwart's management API
(`stalwart-internal:8080` in `apps`) has no route from outside the cluster,
and a self-hosted runner for this one repo wasn't worth its upkeep.

`aws login` as `julian`, then `scripts/roll-out.sh plan` or
`scripts/roll-out.sh apply`. The script opens an SSH tunnel to the cluster
and a port-forward to the private Service, and closes both at the end. It
never uses the public hostname, which sits behind Authelia forward-auth.

Merging a PR changes nothing in Stalwart: apply from `main` afterwards. CI
only checks formatting and validity. Any unexpected add, change or destroy
in the plan is a stop condition.

State is in the shared bucket under `stalwart-config/`; `julian`'s access to
it comes from [`terraform-state`](https://github.com/KandlerLi/terraform-state)'s
`operator.tf`.

## Secrets

`k3s-apps/stalwart` holds `stalwart_api_token` (Stalwart's admin API key)
and `ses_smtp_username` (the SES relay route's username, also in
`home-infra/monitoring`; rotate both together). The SES password never
reaches this repo: the relay route reads it from Stalwart's
`SES_SMTP_PASSWORD` environment variable, which k3s-apps sets from its
own Secret.
