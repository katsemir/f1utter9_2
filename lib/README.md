Практична робота 9.2, варіант 1 — Особистий щоденник з SQLite.

Можливості
- SQLite через `sqflite`
- 3 таблиці + many-to-many зв'язок: `journal_entries`, `tags`, `entry_tags`
- Singleton `DatabaseHelper`
- CRUD для записів і тегів
- Транзакція при збереженні запису разом із тегами
- JOIN queries для отримання тегів запису та фільтрації по тегах
- Пошук по `title` / `content` через `LIKE`
- Статистика: mood breakdown, entries per month, most used tags, writing streak
- Timeline, Calendar, Statistics, Tags management

Database schema

journal_entries
- `id INTEGER PRIMARY KEY AUTOINCREMENT`
- `title TEXT NOT NULL`
- `content TEXT NOT NULL`
- `mood TEXT NOT NULL`
- `created_at TEXT NOT NULL`
- `updated_at TEXT NOT NULL`
- `is_favorite INTEGER NOT NULL DEFAULT 0`
- `word_count INTEGER NOT NULL DEFAULT 0`

tags
- `id INTEGER PRIMARY KEY AUTOINCREMENT`
- `name TEXT NOT NULL UNIQUE`
- `color TEXT NOT NULL`
- `created_at TEXT NOT NULL`

entry_tags
- `entry_id INTEGER NOT NULL`
- `tag_id INTEGER NOT NULL`
- `PRIMARY KEY (entry_id, tag_id)`
- foreign keys to `journal_entries(id)` and `tags(id)` with `ON DELETE CASCADE`

Індекси
- `idx_entries_created_at`
- `idx_entries_mood`
- `idx_tags_name`

Запуск
```bash
flutter pub get
flutter run
```