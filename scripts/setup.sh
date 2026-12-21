#!/usr/bin/env bash
# Install linkly on a RHEL 9 host. Run from the repo root: sudo ./scripts/setup.sh
set -euo pipefail

dnf install -y python3.11 python3.11-pip postgresql15-server postgresql15 redis6

[[ -f /var/lib/pgsql/data/PG_VERSION ]] || postgresql-setup --initdb
# Password auth over localhost (RHEL default is ident)
sed -i -E '/^host\s+(all)\s+all\s+(127\.0\.0\.1\/32|::1\/128)/s/ident$/scram-sha-256/' /var/lib/pgsql/data/pg_hba.conf
systemctl enable --now postgresql redis6
systemctl reload postgresql

id linkly &>/dev/null || useradd --system --home-dir /opt/linkly --shell /sbin/nologin linkly
install -d /opt/linkly
cp -r app db requirements.txt /opt/linkly/
python3.11 -m venv /opt/linkly/venv
/opt/linkly/venv/bin/pip install -q -r /opt/linkly/requirements.txt

if [[ ! -f /etc/linkly.env ]]; then
  pw=$(openssl rand -hex 16)
  cd /tmp
  sudo -u postgres psql -v ON_ERROR_STOP=1 <<SQL
SET password_encryption = 'scram-sha-256';
DROP ROLE IF EXISTS linkly;
CREATE ROLE linkly LOGIN PASSWORD '$pw';
SQL
  sudo -u postgres createdb -O linkly linkly
  cd - >/dev/null
  (umask 077; cat > /etc/linkly.env <<ENV
DATABASE_URL=postgresql://linkly:$pw@127.0.0.1:5432/linkly
REDIS_URL=redis://127.0.0.1:6379/0
ENV
  )
fi

set -a; source /etc/linkly.env; set +a
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f db/schema.sql

install -m 0644 deploy/linkly.service /etc/systemd/system/linkly.service
systemctl daemon-reload
systemctl enable linkly
systemctl restart linkly
echo "Done. Check with: ./scripts/smoke.sh"
