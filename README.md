# Uptime monitor

Every 5 minutes a systemd timer on a VPS requests each URL in `sites.txt`. A
site that fails twice in a row triggers a "DOWN" email, and a "RECOVERED"
email follows when it answers 200 again. If an email fails to send, the next
run tries again.

It used to run on GitHub Actions, but GitHub ran the 5-minute schedule only
17 times in a week, so most outages were never seen.

Emails go through Brevo's SMTP relay. Don't switch to a Brevo API key: API
keys only work from allow-listed IPs.

## Install

    sudo git clone https://github.com/anaskasmi/uptime-monitor.git /opt/uptime-monitor
    sudo install -m 600 /dev/null /etc/uptime-monitor.env
    sudoedit /etc/uptime-monitor.env   # BREVO_SMTP_LOGIN=, BREVO_SMTP_KEY=, ALERT_FROM=, ALERT_TO=
    sudo systemctl link /opt/uptime-monitor/systemd/uptime-monitor.service /opt/uptime-monitor/systemd/uptime-monitor.timer
    sudo systemctl enable --now uptime-monitor.timer

## Use

- Add or remove a site: edit `sites.txt`, push, then run
  `sudo git -C /opt/uptime-monitor pull` on the VPS.
- See the latest checks: `journalctl -u uptime-monitor -n 30`
- Check that alerts reach you:

      sudo systemd-run --wait --pipe -p DynamicUser=yes -p EnvironmentFile=/etc/uptime-monitor.env /opt/uptime-monitor/check.sh test
