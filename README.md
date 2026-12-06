# Uptime monitor

Every 5 minutes GitHub Actions requests each URL in `sites.txt`. A site that
fails twice in a row triggers a "DOWN" email, and a "RECOVERED" email follows
when it answers 200 again. Emails go through Brevo's SMTP relay; the SMTP
login, SMTP key and addresses are repository secrets (`BREVO_SMTP_LOGIN`,
`BREVO_SMTP_KEY`, `ALERT_FROM`, `ALERT_TO`). Don't switch back to a Brevo API
key: API keys only work from allow-listed IPs, and runners change IP every run.

Add or remove a site by editing `sites.txt`.

To check that alerts reach you, run the workflow by hand with "test_alert"
ticked.
