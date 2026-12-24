#!/usr/bin/env bash
set -euo pipefail

# 1. .env
if [ -f .env ]; then
  set -a
  source .env
  set +a
else
  echo "Файл .env не найден."
  exit 1
fi

# 2. Проверки
for var in YC_TOKEN YC_CLOUD_ID YC_FOLDER_ID; do
  if [ -z "${!var:-}" ]; then
    echo "Переменная $var не задана в .env"
    exit 1
  fi
done

# 3. Terraform backend
echo "Шаг 1: Terraform backend init"
terraform -chdir=terraform/backend init -reconfigure

echo "Шаг 2: Terraform backend apply"
terraform -chdir=terraform/backend apply -auto-approve

echo "Шаг 3: Сохраняем outputs"
terraform -chdir=terraform/backend output -json > terraform/backend/backend_outputs.json

# 4. Прописываем ключи в .env (если ещё не прописаны)
BUCKET_NAME=$(jq -r '.bucket_name.value' terraform/backend/backend_outputs.json)
ACCESS_KEY=$(jq -r '.access_key.value' terraform/backend/backend_outputs.json)
SECRET_KEY=$(jq -r '.secret_key.value' terraform/backend/backend_outputs.json)

if ! grep -q "^TF_BACKEND_BUCKET=" .env; then
  echo "TF_BACKEND_BUCKET=${BUCKET_NAME}" >> .env
fi
if ! grep -q "^TF_BACKEND_ACCESS_KEY=" .env; then
  echo "TF_BACKEND_ACCESS_KEY=${ACCESS_KEY}" >> .env
fi
if ! grep -q "^TF_BACKEND_SECRET_KEY=" .env; then
  echo "TF_BACKEND_SECRET_KEY=${SECRET_KEY}" >> .env
fi

echo " Backend готов, ключи записаны в .env"
