#!/usr/bin/env bash
# «Мавпа хаосу»: навмисно ламає сервіс, щоб потренуватися його лагодити.
# Використання:
#   ./chaos/break.sh          — випадкова поломка (сюрприз!)
#   ./chaos/break.sh 1..4     — конкретна поломка (для викладача)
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

  🚨🚨🚨  АЛЕРТ! 03:00 ночі  🚨🚨🚨
  Користувачі скаржаться: «з сайтом щось не так!»

  Ваше завдання — знайти причину і полагодити сервіс.
  Корисні команди:
     docker ps -a              — які контейнери працюють?
     docker logs web           — що пише сервіс у журнал?
     curl -i localhost:8080    — що бачить користувач?
     docker stats --no-stream  — скільки ресурсів їсть контейнер?
     docker exec web ls /usr/share/nginx/html   — що лежить на сервері?

  Коли полагодите — перевірте:  ./chaos/check.sh
EOF
