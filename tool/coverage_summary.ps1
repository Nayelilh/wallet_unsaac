$total = 0
$hit = 0
$files = @()
$lf = 0
$lh = 0
$current = $null

foreach ($line in Get-Content coverage/lcov.info) {
  if ($line -like 'SF:*') {
    $current = $line.Substring(3)
    $lf = 0
    $lh = 0
  } elseif ($line -like 'LF:*') {
    $lf = [int]$line.Substring(3)
  } elseif ($line -like 'LH:*') {
    $lh = [int]$line.Substring(3)
  } elseif ($line -eq 'end_of_record') {
    $total += $lf
    $hit += $lh
    $pct = if ($lf -gt 0) { [math]::Round(100 * $lh / $lf, 1) } else { 100 }
    $files += [pscustomobject]@{
      Archivo    = $current
      Lineas     = $lf
      Cubiertas  = $lh
      Porcentaje = $pct
    }
  }
}

'Cobertura total: {0:N1} % ({1} de {2} líneas)' -f (100 * $hit / $total), $hit, $total
''
'Archivos con menor cobertura:'
$files | Sort-Object Porcentaje | Select-Object -First 12 | Format-Table -AutoSize