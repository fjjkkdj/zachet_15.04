# Infrastructure_Builder.ps1
# Скрипт генерации команд развертывания пользователей и папок

$csvPath = ".\employees_dump.csv"
$outputFile = ".\Deploy_Commands.txt"

# Проверка наличия CSV
if (-not (Test-Path $csvPath)) {
    Write-Host "ОШИБКА: Файл $csvPath не найден" -ForegroundColor Red
    exit 1
}

# Чтение CSV с учетом BOM и пустых строк
$employees = Import-Csv -Path $csvPath | Where-Object {
    $_.Фамилия -and $_.Имя -and $_.Отдел -and $_.Отдел -ne ""
}

# Счетчики
$devCount = 0
$qaCount = 0
$managersCount = 0

# Массивы для хранения логинов
$devLogins = @()
$qaLogins = @()
$managersLogins = @()

# Генерация команд
$commands = @()

# Заголовок для файла команд
$commands += "# Команды для развертывания пользователей (Linux-like)"
$commands += "# Создание групп"
$commands += "groupadd DevGroup"
$commands += "groupadd QAGroup"
$commands += "groupadd ManagersGroup"
$commands += ""

foreach ($emp in $employees) {
    $firstName = $emp.Имя
    $lastName = $emp.Фамилия
    $dept = $emp.Отдел
    $login = ($firstName + "." + $lastName).ToLower()
    
    # Генерация команды useradd
    $userCmd = "useradd -m -s /bin/bash $login"
    $commands += "# $firstName $lastName ($dept)"
    $commands += $userCmd
    
    # Добавление в группу и счетчики
    switch ($dept) {
        "Dev" {
            $commands += "usermod -aG DevGroup $login"
            $devCount++
            $devLogins += $login
        }
        "QA" {
            $commands += "usermod -aG QAGroup $login"
            $qaCount++
            $qaLogins += $login
        }
        "Managers" {
            $commands += "usermod -aG ManagersGroup $login"
            $managersCount++
            $managersLogins += $login
        }
    }
    $commands += ""
}

# Создание структуры папок
$commands += "# Создание структуры папок на файловом сервере"
$commands += "mkdir -p /srv/shared/Dev"
$commands += "mkdir -p /srv/shared/Testing"
$commands += "mkdir -p /srv/shared/Managers"
$commands += ""

# Права доступа
$commands += "# Установка прав доступа"
$commands += "chown root:DevGroup /srv/shared/Dev"
$commands += "chmod 770 /srv/shared/Dev"

$commands += "chown root:QAGroup /srv/shared/Testing"
$commands += "chmod 770 /srv/shared/Testing"

$commands += "chown root:ManagersGroup /srv/shared/Managers"
$commands += "chmod 770 /srv/shared/Managers"

# Дополнительные права: QA на чтение Dev
$commands += "# QA - только чтение Dev"
$commands += "setfacl -m g:QAGroup:rx /srv/shared/Dev"

# Менеджеры на чтение Testing
$commands += "# Менеджеры - только чтение Testing"
$commands += "setfacl -m g:ManagersGroup:rx /srv/shared/Testing"

# Запись в файл
$commands | Out-File -FilePath $outputFile -Encoding utf8

# Вывод статистики в консоль
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Обработано разработчиков: $devCount" -ForegroundColor Green
Write-Host "Обработано тестировщиков: $qaCount" -ForegroundColor Green
Write-Host "Обработано менеджеров: $managersCount" -ForegroundColor Green
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Файл команд создан: $outputFile" -ForegroundColor Yellow