import re
from pathlib import Path
from statistics import median


def parse_explain(text: str) -> dict:
    result = {
        "time_ms": None,
        "measurements": 0,
        "join_type": "?",
        "scan_type": "?",
        "buffers_hit": 0,
        "buffers_read": 0,
    }

    matches = list(re.finditer(r"Execution Time:\s*([\d.]+)\s*ms", text))
    if matches:
        times = [float(match.group(1)) for match in matches]
        result["time_ms"] = median(times)
        result["measurements"] = len(times)

        # Для плана выбираем замер с временем, ближайшим к медиане.
        run = min(range(len(times)), key=lambda i: abs(times[i] - result["time_ms"]))
        start = matches[run - 1].end() if run else 0
        text = text[start:matches[run].end()]

    joins = re.findall(r"\b(Nested Loop|Hash Join|Merge Join)\b", text)
    if joins:
        result["join_type"] = ", ".join(dict.fromkeys(joins))

    # Сравниваем способ доступа именно к таблице bookings, общей для A, B и C.
    m = re.search(
        r"\b((?:Parallel )?(?:Seq Scan|Index Only Scan|Index Scan|Bitmap Heap Scan))"
        r"(?: using \S+)? on (?:benchmark\.)?bookings\b",
        text,
    )
    if m:
        result["scan_type"] = m.group(1)

    m = re.search(r"Buffers:\s*shared\s+hit=(\d+)(?:\s+read=(\d+))?", text)
    if m:
        result["buffers_hit"] = int(m.group(1))
        result["buffers_read"] = int(m.group(2) or 0)

    return result


def format_row(name: str, before: dict, after: dict) -> str:
    t_before = before["time_ms"] or 0
    t_after = after["time_ms"] or 0
    speedup = (t_before / t_after) if t_after else 0

    return (
        f"| {name} "
        f"| {t_before:.1f} "
        f"| {before['join_type']} "
        f"| {before['scan_type']} "
        f"| {t_after:.1f} "
        f"| {after['join_type']} "
        f"| {after['scan_type']} "
        f"| {before['measurements']}/{after['measurements']} "
        f"| {speedup:.2f}× |"
    )


def main():
    pairs = [
        ("А. Загрузка по месяцам", "before_A.txt", "after_A.txt"),
        ("Б. Выручка по типам",    "before_B.txt", "after_B.txt"),
        ("В. Топ-10 клиентов",     "before_C.txt", "after_C.txt"),
    ]

    print("| Запрос | Медиана до (мс) | Соединение до | Сканирование bookings до | "
          "Медиана после (мс) | Соединение после | Сканирование bookings после | "
          "Замеров до/после | Ускорение |")
    print("|---|---:|---|---|---:|---|---|---:|---:|")

    directory = Path(__file__).resolve().parent
    for name, before_file, after_file in pairs:
        before_path = directory / before_file
        after_path = directory / after_file

        if not before_path.exists() or not after_path.exists():
            print(f"| {name} | — | — | — | — | — | — | — | файлы не найдены |")
            continue

        before = parse_explain(before_path.read_text(encoding="utf-8"))
        after = parse_explain(after_path.read_text(encoding="utf-8"))

        print(format_row(name, before, after))


if __name__ == "__main__":
    main()
