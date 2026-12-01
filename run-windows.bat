@echo off
chcp 65001 >nul
cd /d "%~dp0"
if not exist venv (
  echo [1/2] Creating environment...
  python -m venv venv
  call venv\Scripts\activate
  python -m pip install --upgrade pip
  pip install -r requirements.txt
) else (
  call venv\Scripts\activate
)
start "" http://localhost:5000
python app.py
pause
