#!/usr/bin/env bash
cd "$(dirname "$0")"
if [ ! -d venv ]; then
  echo "[1/2] Creating environment..."
  python3 -m venv venv
  source venv/bin/activate
  pip install --upgrade pip
  pip install -r requirements.txt
else
  source venv/bin/activate
fi
( sleep 2; (command -v open >/dev/null && open http://localhost:5000) || xdg-open http://localhost:5000 ) >/dev/null 2>&1 &
python app.py
