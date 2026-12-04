#!/bin/bash
DIR="/Users/yagobentes/.gemini/antigravity/scratch/ipad-mini-resurrection/web-proxy"
IP=$(ipconfig getifaddr en0 2>/dev/null || ipconfig getifaddr en1 2>/dev/null || echo "127.0.0.1")
echo "=================================================="
echo " iPad Mini Remote Rendering Proxy"
echo " Acesse no Safari do iPad: http://${IP}:8088"
echo "=================================================="
exec "$DIR/.venv/bin/uvicorn" server:app --app-dir "$DIR" --host 0.0.0.0 --port 8088
