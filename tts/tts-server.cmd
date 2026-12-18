@echo off
rem ============================================================================
rem py-tts\tts-server.cmd -- local CosyVoice2 TTS service (127.0.0.1:18081).
rem ASCII ONLY. Uses the ASCII junction D:\py-tts (Chinese paths break some deps).
rem ============================================================================
setlocal
set "PY=D:\dsh-voice\.venv-tts\Scripts\python.exe"
set "SCRIPT=D:\dsh-voice\tts\tts_server.py"
"%PY%" "%SCRIPT%" %*
exit /b %errorlevel%
