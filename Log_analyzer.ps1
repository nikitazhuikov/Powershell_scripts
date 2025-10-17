# Log Analysis Script
# Path to logs
$logPath = "C:\Logs\ASMMS"

# Get all error log files
$errorLogs = Get-ChildItem -Path $logPath -Filter "*errors.txt"

# Count errors by type
$errorTypes = @{}

foreach ($logFile in $errorLogs) {
    Write-Host "Обработка файла: $($logFile.Name)" -ForegroundColor Gray
    
    # Используем Get-Content с ReadCount для потокового чтения больших файлов
    try {
        Get-Content -Path $logFile.FullName -ReadCount 1000 | ForEach-Object {
            foreach ($line in $_) {
                if ($line -match 'Exception occurred: (.+)$') {
                    $exceptionType = $matches[1]
                    if ($errorTypes.ContainsKey($exceptionType)) {
                        $errorTypes[$exceptionType]++
                    } else {
                        $errorTypes[$exceptionType] = 1
                    }
                }
            }
        }
    }
    catch {
        Write-Warning "Ошибка при чтении файла $($logFile.Name): $($_.Exception.Message)"
        continue
    }
}

# Display statistics
Write-Host "`n=== ERROR STATISTICS ===" -ForegroundColor Cyan
$errorTypes.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object {
    Write-Host "$($_.Key): $($_.Value)" -ForegroundColor Yellow
}

# Categorize errors
Write-Host "`n=== ERROR CATEGORIES ===" -ForegroundColor Cyan

$categories = @{
    SQL = @()
    Web = @()
    DataProcessing = @()
    Other = @()
}

foreach ($err in $errorTypes.GetEnumerator()) {
    if ($err.Key -match 'Sql') {
        $categories.SQL += [PSCustomObject]@{
            Type = $err.Key
            Count = $err.Value
        }
    }
    elseif ($err.Key -match 'Web|Http') {
        $categories.Web += [PSCustomObject]@{
            Type = $err.Key
            Count = $err.Value
        }
    }
    elseif ($err.Key -match 'NullReference|InvalidOperation|ArgumentNull') {
        $categories.DataProcessing += [PSCustomObject]@{
            Type = $err.Key
            Count = $err.Value
        }
    }
    else {
        $categories.Other += [PSCustomObject]@{
            Type = $err.Key
            Count = $err.Value
        }
    }
}

foreach ($category in $categories.GetEnumerator()) {
    if ($category.Value.Count -gt 0) {
        $totalInCategory = ($category.Value | Measure-Object -Property Count -Sum).Sum
        
        $categoryName = switch ($category.Key) {
            'SQL' { 'SQL Database Errors' }
            'Web' { 'Web Application Errors' }
            'DataProcessing' { 'Data Processing Errors' }
            'Other' { 'Other Errors' }
        }
        
        Write-Host "`n>> $categoryName : $totalInCategory" -ForegroundColor Green
        $category.Value | Sort-Object Count -Descending | ForEach-Object {
            Write-Host "   * $($_.Type): $($_.Count)" -ForegroundColor White
        }
    }
}

# Detailed error descriptions
Write-Host "`n=== ERROR DESCRIPTIONS ===" -ForegroundColor Magenta

$errorDescriptions = @{
    'System.Data.SqlClient.SqlException' = 'SQL query errors, syntax errors, DB connection issues'
    'System.NullReferenceException' = 'Attempt to access null object'
    'System.Web.HttpException' = 'HTTP request errors, dangerous values, validation issues'
    'System.InvalidOperationException' = 'Invalid object state for operation'
    'System.ArgumentNullException' = 'Null argument passed to method'
}

foreach ($err in $errorTypes.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 5) {
    $description = if ($errorDescriptions.ContainsKey($err.Key)) { 
        $errorDescriptions[$err.Key] 
    } else { 
        'No description available' 
    }
    
    Write-Host "`n>> $($err.Key)" -ForegroundColor Yellow
    Write-Host "   Count: $($err.Value)" -ForegroundColor Cyan
    Write-Host "   Description: $description" -ForegroundColor Gray
}

# Analyze specific SQL errors
Write-Host "`n=== SQL ERROR DETAILS ===" -ForegroundColor Cyan

$sqlErrors = @{}
$errorLogs | ForEach-Object {
    Write-Host "Анализ SQL ошибок в файле: $($_.Name)" -ForegroundColor Gray
    
    try {
        # Используем потоковое чтение для больших файлов
        $lineNumber = 0
        $previousLine = ""
        
        Get-Content -Path $_.FullName -ReadCount 1 | ForEach-Object {
            $currentLine = $_[0]
            $lineNumber++
            
            if ($previousLine -match 'Exception occurred: System.Data.SqlClient.SqlException') {
                $errorMsg = $currentLine.Trim()
                if ($errorMsg -ne '' -and $errorMsg -notmatch '^\s*в ') {
                    if ($sqlErrors.ContainsKey($errorMsg)) {
                        $sqlErrors[$errorMsg]++
                    } else {
                        $sqlErrors[$errorMsg] = 1
                    }
                }
            }
            $previousLine = $currentLine
        }
    }
    catch {
        Write-Warning "Ошибка при анализе SQL ошибок в файле $($_.Name): $($_.Exception.Message)"
        continue
    }
}

if ($sqlErrors.Count -gt 0) {
    $sqlErrors.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object {
        Write-Host "* $($_.Key): $($_.Value) times" -ForegroundColor Red
    }
}

# Create text report
$reportPath = "$logPath\error_report_$(Get-Date -Format 'yyyyMMdd_HHmmss').txt"
$totalErrors = ($errorTypes.Values | Measure-Object -Sum).Sum
$uniqueTypes = $errorTypes.Count

$report = "========================================"
$report += "`nERROR ANALYSIS REPORT"
$report += "`n========================================"
$report += "`nDate: $(Get-Date -Format 'dd.MM.yyyy HH:mm:ss')"
$report += "`nLog path: $logPath"
$report += "`n`nSTATISTICS:"
$report += "`nTotal errors: $totalErrors"
$report += "`nUnique types: $uniqueTypes"
$report += "`n`nTOP 10 ERRORS:"

$errorTypes.GetEnumerator() | Sort-Object Value -Descending | Select-Object -First 10 | ForEach-Object {
    $report += "`n$($_.Key): $($_.Value)"
}

$report += "`n`nCATEGORIES:"
foreach ($cat in $categories.GetEnumerator()) {
    if ($cat.Value.Count -gt 0) {
        $catTotal = ($cat.Value | Measure-Object -Property Count -Sum).Sum
        $catName = switch ($cat.Key) {
            'SQL' { 'SQL Database Errors' }
            'Web' { 'Web Application Errors' }
            'DataProcessing' { 'Data Processing Errors' }
            'Other' { 'Other Errors' }
        }
        $report += "`n$catName : $catTotal"
    }
}

if ($sqlErrors.Count -gt 0) {
    $report += "`n`nSQL ERROR DETAILS:"
    $sqlErrors.GetEnumerator() | Sort-Object Value -Descending | ForEach-Object {
        $report += "`n$($_.Key): $($_.Value)"
    }
}

$report += "`n========================================"

$report | Out-File -FilePath $reportPath -Encoding UTF8
Write-Host "`n[OK] Report saved: $reportPath" -ForegroundColor Green

Write-Host "`n=== ANALYSIS COMPLETED ===" -ForegroundColor Cyan