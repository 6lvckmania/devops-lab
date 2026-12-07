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
    echo "❌ Контейнер з'їдає ${cpu}% процесора — щось усередині досі «гріється»"
    ok=false
  fi
fi

if $ok; then
  echo "✅ Сервіс працює! Інцидент закрито."
  if [ -f "$STATE_FILE" ]; then
    case "$(cat "$STATE_FILE")" in
      1) echo "   Причина: контейнер було зупинено (наприклад, сервер перезавантажився)." ;;
      2) echo "   Причина: помилка в конфігурації (servr замість server) після «нової фічі»." ;;
      3) echo "   Причина: зник файл index.html — хтось «прибрав» зайве на сервері." ;;
      4) echo "   Причина: процес-«майнер» з'їдав увесь процесор." ;;
    esac
    rm -f "$STATE_FILE"
  fi
  echo "   Тепер напишіть короткий постмортем: що сталося, як знайшли, як не допустити."
else
  echo
  echo "Підказка: якщо контейнер «зіпсований» зсередини, його можна перестворити з чистого образу:"
  echo "   docker compose up -d --build --force-recreate web"
fi
