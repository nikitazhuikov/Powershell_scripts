# Находим самые старые файлы логов
$logPath = "C:\Logs\ASMMS"

# Получаем все файлы .txt и сортируем по дате создания
$allFiles = Get-ChildItem -Path $logPath | Sort-Object -Property LastWriteTime

$oldestTime = $allFiles[0].LastWriteTime.ToString('dd.MM.yyyy')

# Выбираем все файлы с самой ранней датой
$oldestFiles = $allFiles | Where-Object { $_.LastWriteTime.ToString('dd.MM.yyyy') -eq $oldestTime }

$oldestFiles.Delete()