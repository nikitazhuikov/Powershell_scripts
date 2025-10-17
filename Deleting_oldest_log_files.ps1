# Находим самые старые файлы логов
$logPath = "C:\Logs\ASMMS"

# Проверяем существование директории
if (-not (Test-Path -Path $logPath)) {
    Write-Error "Директория логов не найдена: $logPath"
    exit 1
}

# Получаем все файлы .txt и сортируем по дате создания
$allFiles = Get-ChildItem -Path $logPath -Filter "*.txt" | Sort-Object -Property LastWriteTime

# Проверяем наличие файлов
if ($allFiles.Count -eq 0) {
    Write-Warning "Файлы логов не найдены в директории: $logPath"
    exit 0
}

$oldestTime = $allFiles[0].LastWriteTime.ToString('dd.MM.yyyy')

# Выбираем все файлы с самой ранней датой
$oldestFiles = $allFiles | Where-Object { $_.LastWriteTime.ToString('dd.MM.yyyy') -eq $oldestTime }

# Безопасное удаление файлов с обработкой ошибок
foreach ($file in $oldestFiles) {
    try {
        Remove-Item -Path $file.FullName -Force
        Write-Host "Удален файл: $($file.Name)" -ForegroundColor Green
    }
    catch {
        Write-Error "Ошибка при удалении файла $($file.Name): $($_.Exception.Message)"
    }
}