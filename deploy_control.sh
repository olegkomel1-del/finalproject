#!/usr/bin/env bash
set -euo pipefail

# ============================================
# deploy_control.sh — управление management-ВМ
# ============================================

ACTION="${1:-up}"

# 1. Подгружаем .env
if [ -f .env ]; then
  set -a
  source .env
  set +a
else
  echo "Файл .env не найден."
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

# 3. Проверяем наличие terraform/control
if [ ! -d "terraform/control" ]; then
  echo "Папка terraform/control не найдена."
  exit 1
fi

# 4. Если ключей backend нет — вызываем deploy_backend.sh
if [ -z "${TF_BACKEND_BUCKET:-}" ] || [ -z "${TF_BACKEND_ACCESS_KEY:-}" ] || [ -z "${TF_BACKEND_SECRET_KEY:-}" ]; then
  echo "Ключи backend не заданы. Запускаем deploy_backend.sh..."
  ./deploy_backend.sh
  set -a
  source .env
  set +a
fi

# ============================================
# ФУНКЦИИ
# ============================================

function status() {
  echo "Статус management-ВМ:"
  if [ -f "terraform/control/control_outputs.json" ]; then
    echo "  IP: $(jq -r '.control_ip.value' terraform/control/control_outputs.json 2>/dev/null || echo 'нет данных')"
    echo "  Имя: $(jq -r '.control_name.value' terraform/control/control_outputs.json 2>/dev/null || echo 'нет данных')"
  else
    echo "  (control не применена)"
  fi
}

function deploy_up() {
  echo "Шаг 1: Terraform control init"
  terraform -chdir=terraform/control init -reconfigure \
    -backend-config="bucket=${TF_BACKEND_BUCKET}" \
    -backend-config="access_key=${TF_BACKEND_ACCESS_KEY}" \
    -backend-config="secret_key=${TF_BACKEND_SECRET_KEY}"

  echo "Шаг 2: Terraform control apply"
  terraform -chdir=terraform/control apply -auto-approve

  echo "Шаг 3: Сохраняем outputs"
  terraform -chdir=terraform/control output -json > terraform/control/control_outputs.json

  echo " Management-ВМ поднята!"
  jq -r '"IP: " + .control_ip.value' terraform/control/control_outputs.json
}

function deploy_destroy() {
  echo "Уничтожаем management-ВМ..."
  terraform -chdir=terraform/control destroy -auto-approve
  echo " Management-ВМ потушена!"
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
    echo "Использование: $0 [up|destroy|status]"
    exit 1
    ;;
esac
