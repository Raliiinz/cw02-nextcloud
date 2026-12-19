# Nextcloud Deployment

Контрольная работа № 2 по дисциплине «Введение в облачные технологии».

**Автор:** Гарифуллина Ралина, группа 11-301.

Автоматизированное развёртывание Nextcloud в Yandex Cloud.
Terraform создаёт инфраструктуру, Ansible устанавливает и настраивает
программное обеспечение.

## Технологии

- Terraform, Yandex Cloud Provider 0.264.0
- Ansible Core 2.21.7, Python 3.12
- Ubuntu 24.04 LTS
- Apache 2.4, PHP 8.3, PostgreSQL 16
- Nextcloud 30.0.17

## Инфраструктура

- Виртуальная сеть, подсеть и группа безопасности.
- Прерываемая ВМ: 4 vCPU, 8 ГБ RAM, SSD 20 ГБ, standard-v3.
- Публичный IPv4 и DNS-запись типа A.
- Зона доступности: ru-central1-d.
- Доступ по SSH (22) и HTTP (80).

## Развёртывание

### 1. Подготовка окружения

Необходимы Terraform, Yandex Cloud CLI, Python 3.12, Git, SSH,
curl, dig и существующая публичная DNS-зона `vvotNN.itiscl.ru`.

Инструкция по настройке Terraform:
https://yandex.cloud/ru/docs/terraform/quickstart

```bash
git clone https://github.com/Raliiinz/cw02-nextcloud.git
cd cw02-nextcloud

python3.12 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt
```

Если Yandex Cloud CLI ещё не настроен, выполните `yc init`
или авторизуйтесь через университетский аккаунт согласно
выданной инструкции.

Если отсутствует пара SSH-ключей, создайте её:

```bash
ssh-keygen -t ed25519
```

Не перезаписывайте существующие ключи.

### 2. Настройка Terraform

```bash
yc config get folder-id
yc dns zone list
yc vpc subnet list

cp terraform/terraform.tfvars.example terraform/terraform.tfvars
```

Укажите в `terraform/terraform.tfvars` собственные параметры:

```hcl
folder_id           = "YOUR_FOLDER_ID"
student_number      = "00"
zone                = "ru-central1-d"
ssh_public_key_path = "~/.ssh/id_ed25519.pub"
subnet_cidr         = "10.42.0.0/24"
```

Каталог должен соответствовать активному профилю Yandex Cloud CLI.
Номер студента задаётся двумя цифрами. Имена ресурсов,
DNS-зона и домен формируются автоматически.
CIDR не должен пересекаться с существующими подсетями.

```bash
export YC_TOKEN="$(yc iam create-token)"

terraform -chdir=terraform init
terraform -chdir=terraform validate
terraform -chdir=terraform plan
terraform -chdir=terraform apply
```

Подтвердите создание ресурсов вводом `yes`.

### 3. Подготовка Ansible

```bash
VM_IP="$(terraform -chdir=terraform output -raw vm_public_ip)"
DOMAIN="$(terraform -chdir=terraform output -raw nextcloud_domain)"
DNS_ZONE="$(terraform -chdir=terraform output -raw dns_zone_name)"
SSH_KEY="$HOME/.ssh/id_ed25519"

dig +short "$DOMAIN"
yc dns zone list-records "$DNS_ZONE"

ssh -i "$SSH_KEY" "ubuntu@$VM_IP"
```

Приватный SSH-ключ должен соответствовать публичному ключу,
указанному в Terraform. При необходимости измените `SSH_KEY`.

При первом подключении проверьте отпечаток ключа хоста
по журналу загрузки ВМ. Если ВМ ещё загружается,
повторите подключение немного позже.

Выйдите из SSH-сеанса командой `exit`, затем выполните:

```bash
python ansible/generate_inventory.py

cd ansible
ansible-galaxy collection install -r requirements.yml -p ./collections
```

### 4. Установка Nextcloud

При первом развёртывании сгенерируйте случайные пароли:

```bash
export NEXTCLOUD_DB_PASSWORD="$(python -c 'import secrets; print(secrets.token_hex(32))')"
export NEXTCLOUD_ADMIN_PASSWORD="$(python -c 'import secrets; print(secrets.token_hex(24))')"

ansible-playbook playbook.yml --private-key "$SSH_KEY"
```

При повторных запусках используйте те же пароли.
При необходимости сохраните их в менеджере паролей.
Не добавляйте пароли в репозиторий.

Playbook устанавливает системные пакеты, создаёт базу PostgreSQL,
загружает официальный архив Nextcloud, выполняет установку через OCC
и настраивает виртуальный хост Apache.

## Проверка работы

```bash
curl -sI "http://$DOMAIN/" | grep -Ei '^(HTTP/|Location:)'
curl -sI "http://$VM_IP/" | grep -Ei '^(HTTP/|Location:)'
curl -fsS "http://$DOMAIN/status.php"
```

Nextcloud доступен по адресу `http://files.vvotNN.itiscl.ru/`
и по публичному IPv4.

Логин: `admin`. Пароль: значение `NEXTCLOUD_ADMIN_PASSWORD`.

Для проверки идемпотентности:

```bash
ansible-playbook playbook.yml --private-key "$SSH_KEY"

cd ..
export YC_TOKEN="$(yc iam create-token)"
terraform -chdir=terraform plan
```

Ожидается `changed=0`, `failed=0` и `No changes` в Terraform.

## Удаление ресурсов

Из корня проекта, используя исходный файл `terraform.tfvars`
и созданный при развёртывании Terraform state:

```bash
DNS_ZONE="$(terraform -chdir=terraform output -raw dns_zone_name)"

export YC_TOKEN="$(yc iam create-token)"
terraform -chdir=terraform plan -destroy
terraform -chdir=terraform destroy
```

Подтвердите удаление вводом `yes`.

Проверьте результат:

```bash
terraform -chdir=terraform state list
yc compute instance list
yc compute disk list
yc vpc network list
yc vpc subnet list
yc vpc security-group list
yc dns zone list-records "$DNS_ZONE"
```

Ресурсы данного проекта должны быть удалены.
Существующая DNS-зона и записи других работ сохраняются.
Данные Nextcloud удаляются вместе с виртуальной машиной и диском.

## Безопасность

Пароли и IAM-токен передаются через переменные окружения.
State-файлы, приватные ключи, локальные параметры и инвентарь
исключены из Git.

HTTP без TLS и Nextcloud 30 используются согласно требованиям
учебного задания. Доступность прерываемой ВМ не гарантируется
непрерывно.