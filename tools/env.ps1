# Dev environment for Daily (session-only; no system settings are changed).
# Usage in PowerShell:  . .\tools\env.ps1    (note the leading dot)
# Keeps Gradle and pub caches on E: because drive C: is nearly full.
$env:FLUTTER_ROOT     = 'D:\flutter'
$env:ANDROID_HOME     = 'E:\Android\Sdk'
$env:GRADLE_USER_HOME = 'E:\gradle'   # existing Gradle home with 9.5 already downloaded
$env:PUB_CACHE        = 'E:\dev\.pub-cache'
$env:Path = "D:\flutter\bin;E:\Android\Sdk\platform-tools;$env:PUB_CACHE\bin;$env:Path"
New-Item -ItemType Directory -Force $env:GRADLE_USER_HOME, $env:PUB_CACHE | Out-Null
