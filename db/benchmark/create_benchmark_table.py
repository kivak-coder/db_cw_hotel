import re
from pathlib import Path

def parse_explain(text: str) -> dict:
    result = {
        "time_ms": None,
        "scan_type": "?",
        "buffers_hit": 0,
        "buffers_read": 0,
    }

    m = re.search(r"Execution Time:\s*([\d.]+)\s*ms", text)
    if m:
        result["time_ms"] = float(m.group(1))

    m = re.search(r"(Seq Scan|Index Scan|Index Only Scan|Bitmap Heap Scan|"
                  r"Bitmap Index Scan|Nested Loop|Hash Join|Merge Join)",
                  text)
    if m:
        result["scan_type"] = m.group(1)

    m = re.search(r"Buffers:\s*shared\s+hit=(\d+)(?:\s+read=(\d+))?", text)
    if m:
        result["buffers_hit"] = int(m.group(1))
        result["buffers_read"] = int(m.group(2) or 0)

    return result

def format_row(name: str, before: dict, after: dict) -> str:
    """Формирует строку markdown-таблицы."""
    t_before = before["time_ms"] or 0
    t_after = after["time_ms"] or 0
    speedup = (t_before / t_after) if t_after else 0

    return (
        f"| {name} "
        f"| {t_before:.1f} "
        f"| {before['scan_type']} "
        f"| {t_after:.1f} "
        f"| {after['scan_type']} "
        f"| {speedup:.2f}× |"
    )

def main():
    pairs = [
        ("А. Загрузка по месяцам", "before_A.txt", "after_A.txt"),
        ("Б. Выручка по типам",    "before_B.txt", "after_B.txt"),
        ("В. Топ-10 клиентов",     "before_C.txt", "after_C.txt"),
    ]

    print("| Запрос | Время до (мс) | План до | Время после (мс) | План после | Ускорение |")
    print("|---|---|---|---|---|---|")

    for name, before_file, after_file in pairs:
        before_path = Path(before_file)
        after_path = Path(after_file)

        if not before_path.exists() or not after_path.exists():
            print(f"| {name} | — | — | — | — | файлы не найдены |")
            continue

        before = parse_explain(before_path.read_text(encoding="utf-8"))
        after = parse_explain(after_path.read_text(encoding="utf-8"))

        print(format_row(name, before, after))

if __name__ == "__main__":
    main()