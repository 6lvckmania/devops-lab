#!/usr/bin/env bash
# Перевіряє, чи сервіс справді полагоджено.
set -uo pipefail

STATE_FILE="$(dirname "$0")/.state"
ok=true

state="$(docker inspect -f '{{.State.Status}}' web 2>/dev/null || echo missing)"
if [ "$state" != "running" ]; then
  echo "❌ Контейнер web не працює (стан: $state)"
  ok=false
fi

code="$(curl -s -o /dev/null -w '%{http_code}' localhost:8080/ 2>/dev/null)"; code="${code:-000}"
if [ "$code" != "200" ]; then
  echo "❌ Головна сторінка відповідає кодом $code (а має 200)"
  ok=false
fi

if [ "$state" = "running" ]; then
  cpu="$(docker stats --no-stream --format '{{.CPUPerc}}' web | tr -d '%' | cut -d. -f1)"
  if [ "${cpu:-0}" -gt 50 ]; then
    echo "❌ Контейнер з'їдає ${cpu}% процесора — сторонній процес досі працює"
    ok=false
  fi
fi

if $ok; then
  echo "✅ Сервіс працює. Incident resolved."
  if [ -f "$STATE_FILE" ]; then
    case "$(cat "$STATE_FILE")" in
      1) echo "   Причина: контейнер було зупинено (наприклад, сервер перезавантажився)." ;;
      2) echo "   Причина: помилка в конфігурації (servr замість server) після «нової фічі»." ;;
      3) echo "   Причина: зник файл index.html — файл видалили вручну на сервері." ;;
      4) echo "   Причина: сторонній процес завантажив CPU на 100%." ;;
    esac
    rm -f "$STATE_FILE"
  fi
  echo "   Тепер — короткий postmortem (розбір інциденту): що сталося, як знайшли, як не допустити повторення."
else
  echo
  echo "Hint: контейнер, змінений зсередини, простіше перестворити з чистого image:"
  echo "   docker compose up -d --build --force-recreate web"
fi
