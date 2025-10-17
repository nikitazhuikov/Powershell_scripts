# 1. Безопасная остановка и удаление службы
Write-Host "Проверка состояния службы Docker..." -ForegroundColor Yellow

# Проверяем существование службы
$dockerService = Get-Service -Name "docker" -ErrorAction SilentlyContinue
if ($dockerService) {
    if ($dockerService.Status -eq "Running") {
        Write-Host "Остановка службы Docker..." -ForegroundColor Yellow
        try {
            Stop-Service docker -Force -ErrorAction Stop
            Write-Host "Служба Docker успешно остановлена" -ForegroundColor Green
        }
        catch {
            Write-Error "Ошибка при остановке службы Docker: $($_.Exception.Message)"
            exit 1
        }
    }
    
    # Удаляем службу
    Write-Host "Удаление службы Docker..." -ForegroundColor Yellow
    try {
        sc delete docker
        if ($LASTEXITCODE -eq 0) {
            Write-Host "Служба Docker успешно удалена" -ForegroundColor Green
        } else {
            Write-Error "Ошибка при удалении службы Docker"
            exit 1
        }
    }
    catch {
        Write-Error "Ошибка при удалении службы: $($_.Exception.Message)"
        exit 1
    }
} else {
    Write-Host "Служба Docker не найдена, пропускаем удаление" -ForegroundColor Cyan
}

# 2. Удалите старые файлы
Remove-Item -Path "C:\ProgramData\docker" -Recurse -Force -ErrorAction SilentlyContinue

# 3. Создайте папки с правильными правами
New-Item -Type Directory -Path "C:\ProgramData\docker\config" -Force

# 4. Назначьте права
$folders = @("C:\ProgramData\docker", "C:\ProgramData\docker\config")
foreach ($folder in $folders) {
    $Acl = Get-Acl $folder
    $AccessRules = @(
        New-Object System.Security.AccessControl.FileSystemAccessRule("NT AUTHORITY\SYSTEM", "FullControl", "ContainerInherit,ObjectInherit", "None", "Allow"),
        New-Object System.Security.AccessControl.FileSystemAccessRule("BUILTIN\Administrators", "FullControl", "ContainerInherit,ObjectInherit", "None", "Allow")
    )
    foreach ($rule in $AccessRules) {
        $Acl.SetAccessRule($rule)
    }
    Set-Acl $folder $Acl
}

# 5. Создайте конфигурационный файл
Set-Content -Path "C:\ProgramData\docker\config\daemon.json" -Value "{}"

# 6. Зарегистрируйте службу
Write-Host "Регистрация службы Docker..." -ForegroundColor Yellow
try {
    dockerd --register-service
    if ($LASTEXITCODE -eq 0) {
        Write-Host "Служба Docker успешно зарегистрирована" -ForegroundColor Green
    } else {
        Write-Error "Ошибка при регистрации службы Docker"
        exit 1
    }
}
catch {
    Write-Error "Ошибка при регистрации службы: $($_.Exception.Message)"
    exit 1
}

# 7. Запустите службу
Write-Host "Запуск службы Docker..." -ForegroundColor Yellow
try {
    Start-Service docker -ErrorAction Stop
    Write-Host "Служба Docker успешно запущена" -ForegroundColor Green
    
    # Проверяем статус службы
    $dockerService = Get-Service -Name "docker"
    Write-Host "Статус службы Docker: $($dockerService.Status)" -ForegroundColor Cyan
}
catch {
    Write-Error "Ошибка при запуске службы Docker: $($_.Exception.Message)"
    exit 1
}