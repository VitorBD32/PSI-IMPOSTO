$bin = @("18", "17") |
  ForEach-Object { "C:\Program Files\PostgreSQL\$_\bin" } |
  Where-Object { Test-Path (Join-Path $_ "pg_ctl.exe") } |
  Select-Object -First 1
if (-not $bin) { throw "PostgreSQL 18 ou 17 não encontrado." }
$data = Join-Path $env:LOCALAPPDATA "calculadora-tributos-pg"
New-Item -ItemType Directory -Force -Path $data | Out-Null

if (-not (Test-Path (Join-Path $data "PG_VERSION"))) {
  & "$bin\initdb.exe" -D $data -U calculadora --auth=trust --auth-local=trust --auth-host=trust --encoding=UTF8 --locale=C
}

& "$bin\pg_ctl.exe" -D $data -l (Join-Path $data "server.log") -o "-p 5433 -c listen_addresses=localhost" status
if ($LASTEXITCODE -ne 0) {
  & "$bin\pg_ctl.exe" -D $data -l (Join-Path $data "server.log") -o "-p 5433 -c listen_addresses=localhost" start
}

& "$bin\psql.exe" -w -h localhost -p 5433 -U calculadora -d postgres -c "SELECT current_user, inet_server_port();"
