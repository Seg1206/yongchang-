param([string]$Code)
$c=[Net.Sockets.TcpClient]::new('127.0.0.1',9876)
$s=$c.GetStream();$s.ReadTimeout=120000
$b=[Text.Encoding]::UTF8.GetBytes((@{type='execute_code';params=@{code=$Code}}|ConvertTo-Json -Compress));$s.Write($b,0,$b.Length);$r=New-Object byte[] 65536;$n=$s.Read($r,0,$r.Length);[Text.Encoding]::UTF8.GetString($r,0,$n);$c.Close()
