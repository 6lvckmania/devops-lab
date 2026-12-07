# DevOps Lab · НН ІТС

Лабораторне середовище курсу **«DevOps на практиці: від коду до production»**.
Встановлювати нічого не потрібно: достатньо браузера і акаунта GitHub.

| Компонент | Що це | Де |
|---|---|---|
| Static site | Ваша сторінка-профіль (HTML + CSS) | `site/` |
| CI/CD pipeline | Автоматичний конвеєр: перевірка → збірка → публікація | `.github/workflows/pipeline.yml` |
| Tests | Автоматична перевірка сайту перед публікацією | `tests/check_site.py` |
| Docker | Сайт, запакований у контейнер, + система моніторингу | `Dockerfile`, `compose.yaml` |
| Codespaces | Віртуальна машина в хмарі з Docker і терміналом | `.devcontainer/` |
| Chaos engineering | Скрипти, що навмисно вносять збій у сервіс | `chaos/` |
| Incident Simulator | Тренажер розслідування інцидентів | `incident-sim/` → на сайті `/incidents/` |

### Ключові терміни

- **Production** — робоче середовище, яким користуються реальні люди.
- **Commit** — зафіксована зміна коду з описом; з історії commit-ів можна повернути будь-яку версію.
- **CI/CD pipeline** — автоматичний конвеєр, який після кожного commit перевіряє код і публікує нову версію (Continuous Integration / Continuous Delivery).
- **Deploy** — публікація нової версії сервісу.
- **Container / image** — програма разом з усім необхідним для запуску, запакована в стандартний формат; image — шаблон, container — запущений екземпляр.
- **Monitoring / alert** — постійне вимірювання стану сервісу; alert — автоматичне сповіщення, коли щось пішло не так.
- **Incident** — збій, через який сервіс недоступний або працює некоректно.
- **Postmortem** — письмовий розбір інциденту: що сталося, чому, як відновили і як запобігти повторенню.

---

## Lab 1 · Публікуємо сайт

> Сайт — статичний: на самій сторінці нічого ввести не можна. Вміст змінюється у файлі `site/index.html`, а pipeline публікує нову версію.

1. Увійдіть на [github.com](https://github.com).
2. На сторінці цього репозиторію: **Use this template → Create a new repository**. Назва — `my-site`, тип **Public**.
3. У новому репозиторії: **Settings → Pages → Source: GitHub Actions**.
4. Вкладка **Actions**: pipeline завершився з помилкою. Відкрийте його і прочитайте, що повідомляє перевірка.
5. Відкрийте `site/index.html` → ✏️ **Edit** → замініть `ВАШЕ ІМ'Я` у `<title>` і `<h1>`, заповніть About / Skills / Projects.
6. **Commit changes** → у **Actions** pipeline проходить етапи 1 → 2 → 3.
7. Сайт доступний за адресою `https://ВАШ-ЛОГІН.github.io/my-site/`. Далі редагувати можна прямо з сайту — кнопка **Edit on GitHub**.

## Lab 2 · Pipeline зупиняє помилку

1. Видаліть у `site/index.html` будь-який рядок `</ul>` → Commit.
2. Pipeline зупиняється на етапі **«1. Перевірка сайту»**. Зламана версія не публікується — сайт продовжує працювати.
3. Прочитайте повідомлення перевірки: в якому рядку помилка?
4. Виправте → Commit → pipeline проходить.
5. Додатково: додайте `<img src="photo.png">` без самого файлу. Що повідомить перевірка?

## Lab 3 · Docker і моніторинг

1. У своєму репозиторії: **Code → Codespaces → Create codespace on main** (старт ~1–2 хв).
2. У терміналі:

```bash
# Готовий image вебсервера nginx — запуск однією командою
docker run -d --name hello -p 8081:80 nginx
docker ps
curl localhost:8081
docker rm -f hello

# Власний image сайту + система моніторингу Uptime Kuma
docker compose up -d --build
docker ps
```

3. Вкладка **Ports**: порт **8080** — ваш сайт у контейнері, **3001** — Uptime Kuma.
4. Uptime Kuma: створіть акаунт → **Add New Monitor** → **HTTP(s)**, URL `http://web/health`, інтервал 20 с.
5. `docker stop web` → монітор фіксує недоступність і показує alert. `docker start web` → сервіс відновлено.

## Lab 4 · Incident response

**Incident Simulator:** `https://ВАШ-ЛОГІН.github.io/my-site/incidents/` — оберіть інцидент, знайдіть root cause, напишіть postmortem.

**Додатково — chaos engineering у Codespaces:**

```bash
./chaos/break.sh      # вносить випадковий збій у контейнер web
./chaos/check.sh      # перевіряє, чи сервіс відновлено
```

---

### Локальний запуск

Потрібні [Docker Desktop](https://www.docker.com/products/docker-desktop/) та Python 3:

```bash
python3 tests/check_site.py site     # та сама перевірка, що в pipeline
docker compose up -d --build         # сайт: http://localhost:8080, моніторинг: http://localhost:3001
```
