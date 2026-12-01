# Monitoring and alerts (OPS-014)

## Alert on your phone when the server is down (free, 5 minutes to set up)
Use **UptimeRobot** (free plan: 50 checks, every 5 minutes, alerts by e-mail, and Telegram through its app).
1. Sign up at uptimerobot.com, then **Add New Monitor → HTTP(s)**.
2. URL: `https://<your-name>.duckdns.org/healthcheck`. This checks the web server (Caddy), the HTTPS certificate and the game backend (Nakama) together.
3. Interval 5 minutes; alert contact: your e-mail, and the UptimeRobot app on your phone for push alerts.
GitHub Actions is **not** used for this: a check every few minutes would use up the free CI minutes.

## What's running right now
In the app: **More → Moderator tools** (you must be in `AH_ADMIN_IDS`). The top line shows
`Servers: 2 up · 1 in a match · 4 players · 0 waiting`. Game servers report in every second, so this is live.

## CPU and memory
For now, log in with Termux and run `sudo docker stats --no-stream`. A free dashboard (Grafana Cloud free tier)
can come later if needed. Ask Claude when you want it.
