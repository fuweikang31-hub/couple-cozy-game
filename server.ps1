param(
  [int]$Port = 8765
)

$listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Any, $Port)
$listener.Start()
Write-Host "Serving $PSScriptRoot on http://0.0.0.0:$Port/"

try {
  while ($true) {
    $client = $listener.AcceptTcpClient()
    try {
      $stream = $client.GetStream()
      $stream.ReadTimeout = 3000
      $reader = New-Object System.IO.StreamReader($stream, [System.Text.Encoding]::ASCII, $false, 1024, $true)
      $requestLine = $reader.ReadLine()
      while ($true) {
        $line = $reader.ReadLine()
        if ([string]::IsNullOrEmpty($line)) { break }
      }

      $reqPath = "/"
      if ($requestLine -match '^[A-Z]+\s+([^\s?]+)') {
        $reqPath = $Matches[1]
      }

      if ($reqPath -eq "/favicon.ico") {
        $header = "HTTP/1.1 204 No Content`r`nConnection: close`r`n`r`n"
        $hBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
        $stream.Write($hBytes, 0, $hBytes.Length)
      } else {
        $targetFile = if ($reqPath -eq "/tipsy.html") { "tipsy.html" } else { "index.html" }
        $filePath = Join-Path $PSScriptRoot $targetFile
        $bytes = [System.IO.File]::ReadAllBytes($filePath)
        $header = "HTTP/1.1 200 OK`r`nContent-Type: text/html; charset=utf-8`r`nContent-Length: $($bytes.Length)`r`nCache-Control: no-cache`r`nConnection: close`r`n`r`n"
        $hBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
        $stream.Write($hBytes, 0, $hBytes.Length)
        $stream.Write($bytes, 0, $bytes.Length)
      }
      $stream.Flush()
    } catch {
      # Ignore transient client disconnect errors
    } finally {
      $client.Close()
    }
  }
} finally {
  $listener.Stop()
}
