# FinPulze Payments: Secure Cloud Deployment

A FastAPI + PostgreSQL payments dashboard deployed on AWS with Terraform, served over HTTPS, backed up to S3 every 12 hours, and shipped through a GitHub Actions pipeline that blocks vulnerable code.

Live site: https://finpulze-dammy.duckdns.org

## Architecture

- **Infrastructure (Terraform, [terraform/](terraform/))**: EC2 (Ubuntu 24.04, t3.small) in eu-west-2, Elastic IP, security group (22, 80, 443 only), S3 backup bucket with public access blocked, IAM instance role, CloudWatch CPU alarm.
- **Application**: FastAPI container and PostgreSQL 16 container, run by Docker Compose. Both ports are bound to `127.0.0.1` on the host.
- **Edge**: Nginx reverse proxy on the host terminates TLS using a Let's Encrypt certificate (Certbot, auto-renewing) for a DuckDNS domain.
- **Disaster recovery**: `scripts/backup.sh` runs `pg_dump`, compresses it and uploads a timestamped file to S3. Cron runs it at 00:00 and 12:00 UTC.
- **CI/CD (`.github/workflows/deploy.yml`)**: on every push to `main`, Trivy scans the repo and fails on CRITICAL findings. Only if the scan passes are the files copied to the server over SCP and the containers rebuilt over SSH.

## Deliverables and evidence

| # | Deliverable | Evidence |
|---|---|---|
| D1 | Infrastructure as code | [terraform/](terraform/) code; [docs/evidence/d1-terraform.txt](docs/evidence/d1-terraform.txt) (plan shows no drift, plus outputs) |
| D2 | Secrets in a locked-down `.env` | [docs/evidence/d2-d4-server-state.txt](docs/evidence/d2-d4-server-state.txt) (mode `-rw-------`, values hidden) |
| D3 | HTTPS with a valid certificate | [docs/evidence/d3-certbot.txt](docs/evidence/d3-certbot.txt), [docs/evidence/d3-https-curl.txt](docs/evidence/d3-https-curl.txt) (301 redirect, trusted HTTPS health check) |
| D4 | App and DB not exposed publicly | [docs/evidence/d4-listening.txt](docs/evidence/d4-listening.txt) (127.0.0.1 only), [docs/evidence/d4-external-timeout.txt](docs/evidence/d4-external-timeout.txt) (outside connection times out), [docs/evidence/d2-d4-server-state.txt](docs/evidence/d2-d4-server-state.txt) |
| D5 | Automated file copy | [Actions runs](https://github.com/dammy123-ai/FinPulze-Project/actions): green runs copy files by SCP |
| D6 | Automated rebuild and restart | Same runs; the dashboard heading changed to "v2" after a push, with no manual server access |
| D7 | CPU alarm | [docs/screenshots/d7-cloudwatch-alarm.png](docs/screenshots/d7-cloudwatch-alarm.png) (state OK, CPU > 80% rule) |
| D8 | Database backups in S3 | [docs/evidence/d8-d9-s3-backups.txt](docs/evidence/d8-d9-s3-backups.txt) (timestamped dumps) |
| D9 | 12-hour schedule | [docs/evidence/d9-crontab.txt](docs/evidence/d9-crontab.txt); unattended files at 00:00 and 12:00 UTC on 2026-12-23 in [d8-d9-s3-backups.txt](docs/evidence/d8-d9-s3-backups.txt) |
| D10 | Security gate | Actions run "TEST: add vulnerable dependency to prove Trivy gate": Trivy found CVE-2020-14343 (CRITICAL) and the deploy job was skipped; the revert run is green |

## Key decisions

- **Loopback port binding.** Docker publishes ports on `0.0.0.0` by default, which bypasses host firewall rules. Binding to `127.0.0.1` means only Nginx can reach the app and the database.
- **Write-only backup role.** The server's IAM role can upload and list backups but cannot read or delete them, so a compromised server cannot exfiltrate or destroy its own backups. Restores are done with admin credentials from a laptop.
- **No credentials on the server for AWS.** The instance role provides S3 access; there are no stored access keys.
- **Secrets never in Git.** `.env` is created by hand on the server (generated with `openssl rand`) and is ignored by Git and Docker. The pipeline's SSH details live in GitHub Secrets.
- **Pinned security tooling.** The Trivy action is pinned to a full commit hash, not a version tag. In March 2026 attackers rewrote most of that action's tags (advisory GHSA-69fq-xp46-6x23), which tag pinning cannot defend against.
- **Fail closed.** The deploy job `needs` the scan job, so a vulnerable commit never reaches the server.
- **Stable infrastructure.** The Ubuntu image is looked up as the "most recent" AMI, so a newer upstream image would make Terraform want to replace the running server. `ignore_changes = [ami]` stops a routine plan from becoming destructive; a production setup would pin an exact AMI ID and roll out updates deliberately.

## Known limitations

- SSH (port 22) is open to the internet because GitHub-hosted runners use changing IP addresses. Access is key-only. A hardened setup would use a self-hosted runner or AWS SSM instead.
- The 12-hour recovery objective holds only while the server is running. When the instance is stopped, backups pause too.
- The CloudWatch alarm changes state but sends no notification. An SNS topic would fix that.
- Backups are never expired. A production setup would add an S3 lifecycle rule.
- Single instance, no high availability.

## Reproduce

1. `cd terraform`, copy `terraform.tfvars.example` to `terraform.tfvars`, set a globally unique bucket name, then run `terraform init` and `terraform apply`.
2. SSH in and create `~/app/.env` with `POSTGRES_USER`, `POSTGRES_PASSWORD`, `POSTGRES_DB`, `DATABASE_URL` and `PAYMENT_GATEWAY_SECRET`. Run `chmod 600` on it.
3. Point a DuckDNS name at the Elastic IP, then configure Nginx and run `certbot --nginx`.
4. Install `scripts/backup.sh` in the home directory and add the 12-hour cron entry.
5. Add the `EC2_HOST`, `EC2_USER` and `EC2_SSH_KEY` GitHub secrets and push to `main`.

## Teardown

Empty the S3 bucket first (Terraform will not delete a non-empty bucket), then run `terraform destroy`.
