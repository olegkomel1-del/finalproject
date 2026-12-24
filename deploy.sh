#!/usr/bin/env bash
set -euo pipefail

# ============================================
# deploy.sh — управление инфраструктурой (3 ВМ)
# ============================================

ACTION="${1:-up}"

# 1. Подгружаем .env
if [ -f .env ]; then
  set -a
  source .env
  set +a
else
  echo "Файл .env не найден. Скопируйте .env.example в .env и заполните значения."
  exit 1
fi

# 2. Проверяем переменные
for var in YC_TOKEN YC_CLOUD_ID YC_FOLDER_ID; do
  if [ -z "${!var:-}" ]; then
    echo "Переменная $var не задана в .env"
    exit 1
  fi
done

echo ".env загружен. Действие: $ACTION"

# 3. Автогенерация SSH-ключа
SSH_KEY_PATH="${HOME}/.ssh/id_ed25519"
SSH_PUB_PATH="${SSH_KEY_PATH}.pub"

if [ ! -f "${SSH_PUB_PATH}" ]; then
  echo "SSH-ключ не найден. Генерируем новый..."
  mkdir -p "${HOME}/.ssh"
  ssh-keygen -t ed25519 -f "${SSH_KEY_PATH}" -N "" -C "deploy@finalproject"
fi

SSH_PUB_KEY=$(cat "${SSH_PUB_PATH}")

if ! grep -q "^TF_VAR_ssh_public_key=" .env; then
  echo "Добавляем TF_VAR_ssh_public_key в .env"
  echo "TF_VAR_ssh_public_key=\"${SSH_PUB_KEY}\"" >> .env
  export TF_VAR_ssh_public_key="${SSH_PUB_KEY}"
fi

# 4. Если ключей backend нет — вызываем deploy_backend.sh
if [ -z "${TF_BACKEND_BUCKET:-}" ] || [ -z "${TF_BACKEND_ACCESS_KEY:-}" ] || [ -z "${TF_BACKEND_SECRET_KEY:-}" ]; then
  echo "Ключи backend не заданы. Запускаем deploy_backend.sh..."
  ./deploy_backend.sh
  set -a
  source .env
  set +a
fi

# 5. Проверяем наличие terraform/infra
if [ ! -d "terraform/infra" ]; then
  echo "Папка terraform/infra не найдена."
  exit 1
fi

# ============================================
# ФУНКЦИИ
# ============================================

function status() {
  echo "Статус инфраструктуры (3 ВМ):"
  echo ""
  echo "--- Infra (VPC + ВМ) ---"
  if [ -f "terraform/infra/infra_outputs.json" ]; then
    echo "  ВМ:"
    jq -r '.vm_names.value[]' terraform/infra/infra_outputs.json 2>/dev/null || echo "  (нет данных)"
    echo "  IP-адреса:"
    jq -r '.vm_ips.value[]' terraform/infra/infra_outputs.json 2>/dev/null || echo "  (нет данных)"
  else
    echo "  (infra не применена)"
  fi
}

function deploy_up() {
  echo "Шаг 1: Terraform infra init с remote backend"
  terraform -chdir=terraform/infra init -reconfigure \
    -backend-config="bucket=${TF_BACKEND_BUCKET}" \
    -backend-config="access_key=${TF_BACKEND_ACCESS_KEY}" \
    -backend-config="secret_key=${TF_BACKEND_SECRET_KEY}"

  echo "Шаг 2: Terraform infra apply"
  terraform -chdir=terraform/infra apply -auto-approve

  echo "Шаг 3: Генерируем Ansible inventory"
  terraform -chdir=terraform/infra output -json > terraform/infra/infra_outputs.json

  mkdir -p ansible/inventory
  jq -r '.vm_ips.value[]' terraform/infra/infra_outputs.json | awk '{print "node" NR " ansible_host=" $1 " ansible_user=ubuntu"}' > ansible/inventory/hosts.ini

  echo "Inventory сгенерирован: ansible/inventory/hosts.ini"

  if [ -f "ansible/site.yml" ]; then
    echo "Шаг 4: Запуск Ansible-плейбука"
    cd ansible
    ansible-playbook -i inventory/hosts.ini site.yml
  else
    echo "Ansible-плейбук ansible/site.yml не найден. Пропускаем шаг 4."
  fi

  echo " Развёртывание инфраструктуры завершено!"
}

function deploy_destroy() {
  echo "Уничтожаем инфраструктуру (3 ВМ)..."

  if [ -d "terraform/infra" ]; then
    echo "Уничтожаем infra (ВМ, VPC)..."
    terraform -chdir=terraform/infra init -reconfigure \
      -backend-config="bucket=${TF_BACKEND_BUCKET}" \
      -backend-config="access_key=${TF_BACKEND_ACCESS_KEY}" \
      -backend-config="secret_key=${TF_BACKEND_SECRET_KEY}"
    terraform -chdir=terraform/infra destroy -auto-approve
  fi

  echo " Инфраструктура потушена!"
}

case "$ACTION" in
  up)
    deploy_up
    ;;
  destroy)
    deploy_destroy
    ;;
  status)
    status
    ;;
  *)
    echo "Неизвестное действие: $ACTION"
    echo "Использование: $0 [up|destroy|status]"
    exit 1
    ;;
esac
