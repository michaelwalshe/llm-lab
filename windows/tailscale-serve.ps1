# Publish Open WebUI to your tailnet over HTTPS. Run in an ELEVATED PowerShell on the Windows PC
# (serving a file needs admin on Windows; the proxy alone doesn't).
#
# Prerequisites: Tailscale installed and logged in on the PC and your phone; in the Tailscale
# admin console, MagicDNS and HTTPS certificates enabled (DNS page).
#
# Result:
#   https://<pc>.<tailnet>.ts.net:8443  -> Open WebUI (127.0.0.1:3000)
#   https://<pc>.<tailnet>.ts.net/chat  -> redirect to :8443
# Only devices on your tailnet can reach these. Nothing is exposed to the internet (that would be `tailscale funnel`).
$ErrorActionPreference = "Stop"

$dir = "C:\ProgramData\llm-lab"
New-Item -ItemType Directory -Force $dir | Out-Null
Copy-Item -Force "$PSScriptRoot\chat-redirect.html" "$dir\chat-redirect.html"

tailscale serve --bg --https=8443 http://127.0.0.1:3000
tailscale serve --bg --set-path=/chat "$dir\chat-redirect.html"
tailscale serve status
