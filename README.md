# Nextcloud Deployment

Контрольная работа № 2 по дисциплине
«Введение в облачные технологии».

**Автор:** Гарифуллина Ралина, группа 11-301.

## Назначение

Автоматизированное развёртывание Nextcloud в Yandex Cloud
с использованием Terraform и Ansible.

Terraform создаёт облачную инфраструктуру, а Ansible устанавливает
и настраивает Apache, PHP, PostgreSQL и Nextcloud.

Установка Nextcloud выполняется из официального архива
через утилиту OCC без использования веб-мастера установки.

## Технологии

| Компонент | Версия |
|---|---|
| Terraform | >= 1.5.0, < 2.0.0 |
| Yandex Cloud Terraform Provider | 0.264.0 |
| Python | 3.12 |
| Ansible Core | 2.21.7 |
| community.general | 14.0.1 |
| community.postgresql | 5.1.1 |
| Ubuntu | 24.04 LTS |
| Apache | 2.4 |
| PHP | 8.3 |
| PostgreSQL | 16 |
| Nextcloud | 30.0.17 |

## Архитектура

```mermaid
flowchart TD
    U[Пользователь]
    DNS[Cloud DNS: A-запись]
    VM[Виртуальная машина Ubuntu 24.04]
    Apache[Apache 2.4 + PHP 8.3]
    NC[Nextcloud 30.0.17]
    DB[(PostgreSQL 16)]
    Data[Каталог данных Nextcloud]

    TF[Terraform]
    AN[Ansible]

    U --> DNS
    DNS --> VM
    VM --> Apache
    Apache --> NC
    NC --> DB
    NC --> Data

    TF -. Создание инфраструктуры .-> VM
    TF -. Создание A-записи .-> DNS
    AN -. Установка и настройка .-> VM
```

## Облачные ресурсы

Terraform создаёт:

- виртуальную сеть;
- подсеть;
- группу безопасности;
- виртуальную машину с публичным IPv4-адресом;
- A-запись в существующей публичной DNS-зоне.

Все ресурсы создаются одним root-модулем Terraform
с использованием одного state-файла.

### Характеристики виртуальной машины

| Параметр | Значение |
|---|---|
| Зона доступности | ru-central1-d |
| Платформа | standard-v3 |
| ОС | Ubuntu 24.04 LTS |
| vCPU | 4 |
| Доля vCPU | 100% |
| RAM | 8 ГБ |
| Диск | network-ssd, 20 ГБ |
| Прерываемость | true |
| Публичный IPv4 | NAT |
| SSH-пользователь | ubuntu |

### Группа безопасности

| Направление | Протокол | Порт | CIDR |
|---|---|---|---|
| Входящий | TCP | 22 | 0.0.0.0/0 |
| Входящий | TCP | 80 | 0.0.0.0/0 |
| Исходящий | ANY | 0–65535 | 0.0.0.0/0 |

PostgreSQL доступен локально внутри виртуальной машины.

## Структура репозитория

```text
cw02-nextcloud/
├── ansible/
│   ├── ansible.cfg
│   ├── generate_inventory.py
│   ├── playbook.yml
│   ├── requirements.yml
│   ├── tasks/
│   │   ├── packages.yml
│   │   ├── database.yml
│   │   ├── nextcloud.yml
│   │   └── apache.yml
│   └── templates/
│       └── nextcloud.conf.j2
├── terraform/
│   ├── .terraform.lock.hcl
│   ├── compute.tf
│   ├── data.tf
│   ├── dns.tf
│   ├── locals.tf
│   ├── network.tf
│   ├── outputs.tf
│   ├── providers.tf
│   ├── security_group.tf
│   ├── terraform.tfvars.example
│   ├── variables.tf
│   └── versions.tf
├── .gitignore
├── requirements.txt
└── README.md
```

## Предварительные требования

Для развёртывания необходимо:

- Terraform;
- Yandex Cloud CLI;
- Python 3.12;
- SSH-клиент;
- Git;
- утилиты curl и dig;
- доступ к каталогу Yandex Cloud с необходимыми правами и квотами;
- существующая публичная DNS-зона с именем `vvotNN`
  и доменом `vvotNN.itiscl.ru.`;
- пара SSH-ключей.

Команды предназначены для Linux и macOS.

## Инструкция по развёртыванию

Все команды выполняются из корня клонированного репозитория,
если отдельно не указано иное.

### 1. Подготовка окружения

```bash
python3.12 -m venv .venv
source .venv/bin/activate

python -m pip install -r requirements.txt
```

Установите коллекции Ansible:

```bash
cd ansible

ansible-galaxy collection install \
  -r requirements.yml \
  -p ./collections

cd ..
```

### 2. Настройка Yandex Cloud

Авторизуйтесь в Yandex Cloud CLI и выберите нужный каталог.

Проверьте параметры своего аккаунта:

```bash
yc config get folder-id
yc dns zone list
yc vpc subnet list
yc compute zone list
```

Убедитесь, что:

- существует публичная DNS-зона `vvotNN`;
- имя `files.vvotNN.itiscl.ru` свободно;
- выбранный CIDR не пересекается с существующими подсетями;
- доступны необходимые квоты в зоне `ru-central1-d`.

### 3. Настройка SSH-ключа

Используйте существующую пару SSH-ключей.

Если ключей нет, создайте их:

```bash
ssh-keygen -t ed25519
```

Публичный ключ передаётся Terraform через локальный файл
настроек. Приватный ключ используется только SSH и Ansible.

Не перезаписывайте существующие SSH-ключи.

### 4. Настройка Terraform

Создайте локальный файл параметров:

```bash
cp terraform/terraform.tfvars.example \
   terraform/terraform.tfvars
```

Пример содержимого для пользователя с номером `00`:

```hcl
folder_id           = "YOUR_FOLDER_ID"
student_number      = "00"
zone                = "ru-central1-d"
ssh_public_key_path = "~/.ssh/id_ed25519.pub"
subnet_cidr         = "10.42.0.0/24"
```

Замените `YOUR_FOLDER_ID` на идентификатор своего каталога.

Укажите собственный номер студента в виде строки из двух цифр.

Например, для номера `02` укажите:

```hcl
student_number = "02"
```

Префикс ресурсов, имя DNS-зоны и домен Nextcloud будут
сформированы автоматически.

При необходимости измените CIDR подсети и путь к публичному
SSH-ключу.

Локальный файл `terraform.tfvars` исключён из Git.

### 5. Авторизация Terraform

Получите IAM-токен:

```bash
export YC_TOKEN="$(yc iam create-token)"
```

При истечении срока действия токена выполните эту команду
повторно.

Токен не записывается в файлы конфигурации.

### 6. Создание облачной инфраструктуры

```bash
terraform -chdir=terraform init
terraform -chdir=terraform validate
terraform -chdir=terraform plan -out=nextcloud.tfplan
terraform -chdir=terraform apply nextcloud.tfplan
```

Будут созданы пять Terraform-ресурсов.
Загрузочный диск создаётся вместе с виртуальной машиной.

Если загрузка провайдера через Terraform Registry недоступна,
настройте официальное зеркало Yandex Cloud согласно документации:

https://yandex.cloud/ru/docs/tutorials/infrastructure-management/terraform-quickstart

Получите выходные параметры:

```bash
terraform -chdir=terraform output
```

Сохраните их в переменные текущего терминала:

```bash
VM_IP="$(terraform -chdir=terraform output -raw vm_public_ip)"
NEXTCLOUD_DOMAIN="$(terraform -chdir=terraform output -raw nextcloud_domain)"
DNS_ZONE_NAME="$(terraform -chdir=terraform output -raw dns_zone_name)"
```

Проверьте DNS-запись:

```bash
dig +short "$NEXTCLOUD_DOMAIN"
yc dns zone list-records "$DNS_ZONE_NAME"
```

Полученный IP-адрес должен совпадать с `vm_public_ip`.

### 7. Проверка SSH-подключения

Укажите путь к приватному SSH-ключу, соответствующему
публичному ключу из `terraform.tfvars`:

```bash
SSH_PRIVATE_KEY="$HOME/.ssh/id_ed25519"
```

При необходимости дождитесь завершения загрузки виртуальной машины.

Подключитесь:

```bash
ssh -i "$SSH_PRIVATE_KEY" "ubuntu@$VM_IP"
```

При первом подключении проверьте отпечаток ключа хоста.
Его можно найти в журнале загрузки созданной виртуальной машины.

После проверки выйдите из SSH-сеанса:

```bash
exit
```

### 8. Генерация инвентаря Ansible

```bash
python ansible/generate_inventory.py
```

Скрипт получает публичный IPv4-адрес и доменное имя
из выходных переменных Terraform и генерирует статический
INI-инвентарь `ansible/inventory.ini`.

Инвентарь содержит один хост.

При пересоздании инфраструктуры необходимо повторно
сгенерировать инвентарь.

### 9. Подготовка паролей

При первом развёртывании на чистой виртуальной машине
сгенерируйте случайные пароли:

```bash
export NEXTCLOUD_DB_PASSWORD="$(python -c 'import secrets; print(secrets.token_hex(32))')"

export NEXTCLOUD_ADMIN_PASSWORD="$(python -c 'import secrets; print(secrets.token_hex(24))')"
```

Для повторных запусков Playbook используйте те же пароли.

При необходимости сохраните их в защищённом менеджере паролей.
Не добавляйте пароли в исходный код или Git.

### 10. Установка Nextcloud

```bash
cd ansible

ansible-playbook playbook.yml --syntax-check

ansible-playbook playbook.yml \
  --private-key "$SSH_PRIVATE_KEY"

cd ..
```

Playbook автоматически:

1. Проверяет доступность виртуальной машины.
2. Устанавливает Apache, PostgreSQL, PHP и необходимые расширения.
3. Устанавливает пакет ACL.
4. Создаёт пользователя и базу данных PostgreSQL.
5. Скачивает официальный архив Nextcloud 30.0.17
   и проверяет его SHA-256.
6. Распаковывает архив.
7. Создаёт каталог данных.
8. Устанавливает Nextcloud через OCC.
9. Настраивает доверенные домены.
10. Создаёт виртуальный хост Apache из Jinja2-шаблона.
11. Отключает стандартный сайт Apache.
12. Проверяет доступность Nextcloud по HTTP.

Каталог приложения:

```text
/var/www/nextcloud
```

Каталог данных:

```text
/var/www/nextcloud-data
```

Конфигурация виртуального хоста:

```text
/etc/apache2/sites-available/nextcloud.conf
```

## Проверка работы

Выполните из корня проекта:

```bash
curl -sI "http://$NEXTCLOUD_DOMAIN/" \
  | grep -Ei '^(HTTP/|Location:|Server:)'

curl -sI "http://$VM_IP/" \
  | grep -Ei '^(HTTP/|Location:|Server:)'

curl -fsS "http://$NEXTCLOUD_DOMAIN/status.php"

curl -fsS "http://$VM_IP/status.php"
```

Корневые HTTP-запросы должны возвращать код 200 или 302.
В JSON-ответе status.php ожидается `installed: true`.

Откройте в браузере:

```text
http://files.vvotNN.itiscl.ru/
```

Также доступен вход по публичному IPv4-адресу.

Логин администратора: `admin`.

Пароль соответствует значению переменной окружения
`NEXTCLOUD_ADMIN_PASSWORD`.

Для проверки на виртуальной машине можно выполнить:

```bash
sudo -u www-data php /var/www/nextcloud/occ status
sudo apache2ctl configtest
systemctl is-active apache2 postgresql
```

## Проверка идемпотентности

Повторное применение Terraform:

```bash
terraform -chdir=terraform plan
```

Ожидаемый результат:

```text
No changes. Your infrastructure matches the configuration.
```

Повторный запуск Ansible:

```bash
cd ansible

ansible-playbook playbook.yml \
  --private-key "$SSH_PRIVATE_KEY"

cd ..
```

Ожидаемый результат:

```text
changed=0 unreachable=0 failed=0
```

При обновлении кеша пакетов возможны изменения,
вызванные внешними факторами.

Установка Nextcloud пропускается при наличии config/config.php.
Существующая база данных и учётные записи сохраняются.

Конфигурация Apache перезагружается обработчиком только
при изменении связанных файлов или настроек.

## Результаты тестирования

Развёртывание проверено в Yandex Cloud в каталоге автора.

Подтверждены:

- создание облачных ресурсов через Terraform;
- создание DNS-записи;
- успешное SSH-подключение;
- установка Apache 2.4, PHP 8.3 и PostgreSQL 16;
- наличие необходимых PHP-расширений;
- создание базы данных и её владельца;
- установка Nextcloud 30.0.17 через OCC;
- HTTP-доступ по домену и публичному IPv4;
- вход под администратором;
- отсутствие изменений при повторном применении Terraform;
- отсутствие изменений при повторном запуске Ansible.

## Удаление облачных ресурсов

Перед удалением убедитесь, что используется тот же
локальный файл terraform.tfvars, с которым создавались ресурсы.

При необходимости обновите IAM-токен:

```bash
export YC_TOKEN="$(yc iam create-token)"
```

Удалите инфраструктуру:

```bash
terraform -chdir=terraform destroy
```

Подтвердите удаление после проверки плана.

Проверьте результат:

```bash
yc compute instance list
yc dns zone list-records "$DNS_ZONE_NAME"
```

Виртуальная машина, загрузочный диск и созданная A-запись
должны быть удалены.

Существующая DNS-зона и её остальные записи сохраняются.

Удаление виртуальной машины и диска приводит к удалению
данных развёрнутого экземпляра Nextcloud.

## Безопасность

IAM-токен, пароли базы данных и администратора передаются
через переменные окружения.

В репозитории отсутствуют:

- приватные SSH-ключи;
- IAM- и OAuth-токены;
- локальные файлы terraform.tfvars;
- Terraform state-файлы;
- сгенерированный инвентарь Ansible;
- установленные зависимости.

Для вывода задач, работающих с паролями и HTTP-сессиями,
используется no_log.

HTTP без TLS и версия Nextcloud 30 используются
согласно требованиям учебного задания.

Данная конфигурация не предназначена для промышленной
эксплуатации или хранения конфиденциальных данных.

## Использованные источники

- Задание:
  https://docs.itiscl.ru/vvot/2026-2027/cw/cw02/index.html
- Yandex Cloud Terraform:
  https://yandex.cloud/ru/docs/terraform/
- Ansible:
  https://docs.ansible.com/
- Nextcloud 30 Administration Manual:
  https://docs.nextcloud.com/server/30/admin_manual/
- Официальные архивы Nextcloud:
  https://download.nextcloud.com/server/releases/