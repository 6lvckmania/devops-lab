#!/usr/bin/env python3
"""Автоматична перевірка сайту — крок test у CI/CD pipeline перед deploy.

Запуск:  python3 tests/check_site.py site
Код виходу 0 = все добре (pipeline passed), 1 = є помилки (pipeline failed).
"""
from __future__ import annotations

import os
import sys
from html.parser import HTMLParser
from pathlib import Path

VOID_TAGS = {
    "area", "base", "br", "col", "embed", "hr", "img", "input",
    "link", "meta", "source", "track", "wbr",
}
PLACEHOLDER = "ВАШЕ ІМ'Я"


class Checker(HTMLParser):
    def __init__(self) -> None:
        super().__init__()
        self.stack: list[tuple[str, int]] = []
        self.errors: list[str] = []
        self.title = ""
        self.h1 = ""
        self._current: str | None = None
        self.refs: list[str] = []

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        for key in ("src", "href"):
            value = attrs.get(key)
            if value and not value.startswith(("http:", "https:", "mailto:", "#", "data:")):
                self.refs.append(value)
        if tag in VOID_TAGS:
            return
        self.stack.append((tag, self.getpos()[0]))
        if tag in ("title", "h1"):
            self._current = tag

    def handle_endtag(self, tag):
        if tag in VOID_TAGS:
            return
        if not self.stack:
            self.errors.append(f"рядок {self.getpos()[0]}: зайвий закриваючий тег </{tag}>")
            return
        open_tag, line = self.stack[-1]
        if open_tag == tag:
            self.stack.pop()
        else:
            self.errors.append(
                f"рядок {self.getpos()[0]}: очікував </{open_tag}> (відкрито в рядку {line}), а знайшов </{tag}>"
            )
            # пробуємо відновитись
            for i in range(len(self.stack) - 1, -1, -1):
                if self.stack[i][0] == tag:
                    del self.stack[i:]
                    break
        if tag == self._current:
            self._current = None

    def handle_data(self, data):
        if self._current == "title":
            self.title += data
        elif self._current == "h1":
            self.h1 += data


def check(site_dir: Path) -> list[str]:
    index = site_dir / "index.html"
    if not index.exists():
        return [f"не знайдено {index} — головна сторінка зникла!"]

    parser = Checker()
    parser.feed(index.read_text(encoding="utf-8"))
    errors = list(parser.errors)

    for tag, line in parser.stack:
        errors.append(f"рядок {line}: тег <{tag}> відкрито, але не закрито")
    if not parser.title.strip():
        errors.append("немає заголовка сторінки <title>")
    if not parser.h1.strip():
        errors.append("немає головного заголовка <h1>")
    # У самому шаблоні (репозиторій викладача) заглушку дозволено; у копіях учнів — ні.
    template_mode = os.environ.get("ALLOW_PLACEHOLDER") == "true"
    if not template_mode and (PLACEHOLDER in parser.h1 or PLACEHOLDER in parser.title):
        errors.append(f"замініть «{PLACEHOLDER}» на своє ім'я у <h1> та <title>")
    for ref in parser.refs:
        path = ref.split("?")[0].split("#")[0]
        if path.endswith("/"):
            continue  # посилання на розділ (наприклад, incidents/) — збирається окремо
        if path and not (site_dir / path).exists():
            errors.append(f"посилання на файл «{ref}», якого немає в папці {site_dir}")
    return errors


def main() -> int:
    site_dir = Path(sys.argv[1] if len(sys.argv) > 1 else "site")
    errors = check(site_dir)
    if errors:
        print("❌ Перевірка не пройдена. Знайдено помилки:")
        for e in errors:
            print(f"   • {e}")
        print("\nВиправте помилки і зробіть новий commit — pipeline перевірить ще раз.")
        return 1
    print("✅ Усі перевірки пройдено — сайт готовий до deploy.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
