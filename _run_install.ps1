$env:PATH = 'C:\Users\<user>\AppData\Local\Microsoft\WinGet\Packages\Gyan.FFmpeg_Microsoft.Winget.Source_8wekyb3d8bbwe\ffmpeg-9.0.2-full_build\bin;' + $env:PATH
$env:PYTHONIOENCODING = 'utf-8'
& 'D:\dsh-voice\scripts\install.ps1' -TorchIndex 'https://download.pytorch.org/whl/cu121'
exit $LASTEXITCODE
