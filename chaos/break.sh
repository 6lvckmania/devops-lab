#!/usr/bin/env bash
# Chaos engineering: навмисно вносимо збій у сервіс, щоб потренуватися його знаходити і відновлювати.
# (Так роблять великі компанії — наприклад, Netflix Chaos Monkey — щоб перевіряти стійкість систем.)
# Використання:
#   ./chaos/break.sh          — випадковий збій
#   ./chaos/break.sh 1..4     — конкретний сценарій (для викладача)
set -euo pipefail

STATE_FILE="$(dirname "$0")/.state"

if ! docker inspect web >/dev/null 2>&1; then
  echo "Контейнер web не знайдено. Спочатку запустіть: docker compose up -d --build"
  exit 1
fi

scenario="${1:-$(( RANDOM % 4 + 1 ))}"

case "$scenario" in
  1)
    docker stop web >/dev/null
    ;;
  2)
    docker exec web sh -c 'printf "servr {\n  listen 80;\n}\n" > /etc/nginx/conf.d/new-feature.conf'
    docker restart web >/dev/null || true
    ;;
  3)
    docker exec web rm -f /usr/share/nginx/html/index.html
    ;;
  4)
    docker exec -d web sh -c 'yes > /dev/null'
    docker exec -d web sh -c 'yes > /dev/null'
    ;;
  *)
    echo "Невідомий сценарій: $scenario (доступні 1-4)"
    exit 1
    ;;
esac

echo "$scenario" > "$STATE_FILE"
cat <<'EOF'

  [ALERT] production incident: сервіс web працює некоректно

  Завдання: знайти root cause (першопричину) і відновити сервіс.
  Корисні команди:
     docker ps -a              — стан контейнерів
     docker logs web           — логи сервісу
     curl -i localhost:8080    — відповідь, яку бачить користувач
     docker stats --no-stream  — споживання CPU / RAM
     docker exec web ls /usr/share/nginx/html   — файли сайту в контейнері

  Після виправлення перевірте:  ./chaos/check.sh
EOF
