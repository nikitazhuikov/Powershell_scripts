# 1. Остановите и удалите службу
Stop-Service docker -Force
sc delete docker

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
dockerd --register-service

# 7. Запустите службу
Start-Service docker