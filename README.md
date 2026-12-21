# linkly

A URL shortener (FastAPI, PostgreSQL, Redis) used to practise a DevOps toolchain stage by stage.

## Stage 1: run on RHEL 9
    sudo ./scripts/setup.sh
    ./scripts/smoke.sh
    journalctl -u linkly -f

## API
- `POST /links` with `{"url": "..."}` returns a short code
- `GET /{code}` redirects (Redis first, then PostgreSQL)
- `GET /healthz` liveness, `GET /readyz` readiness

## Git
    git init && git add . && git commit -m "Stage 1: API on systemd"

## Roadmap
- [ ] 1 Foundations and API
- [ ] 2 Dockerfile, Compose, GitHub Actions, Trivy (read a Jenkinsfile)
- [ ] 3 kind, Helm, Gateway API
- [ ] 4 Terraform for VPC, EKS, RDS, S3; Ansible for EC2
- [ ] 5 Argo CD (compare Flux), Prometheus, Grafana, OpenTelemetry, APM demo
- [ ] 6 Vault, cosign, Calico or Cilium, OIDC, SIEM
- [ ] 7 k6 load tests
- [ ] 8 Backstage catalog
