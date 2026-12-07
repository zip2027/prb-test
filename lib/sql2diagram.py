"""Использование: python sql2diagram.py schema.sql
Создает er.mmd и class.mmd (Mermaid). Без зависимостей."""
import re, sys

sql = open(sys.argv[1], encoding="utf-8").read()
sql = re.sub(r"--.*", "", sql)
sql = re.sub(r"/\*.*?\*/", "", sql, flags=re.S)
Q = r"[`\"\[]?(\w+)[`\"\]]?"  # имя в кавычках или без

def split(body):  # разбить по запятым верхнего уровня
    parts, depth, cur = [], 0, ""
    for ch in body:
        depth += (ch == "(") - (ch == ")")
        if ch == "," and depth == 0:
            parts.append(cur.strip()); cur = ""
        else:
            cur += ch
    return parts + [cur.strip()]

def names(s):
    return re.findall(r"\w+", s)

tables, fks = {}, []  # tables[t] = [[name, type, set(flags)]]

for m in re.finditer(r"CREATE\s+TABLE\s+(?:IF\s+NOT\s+EXISTS\s+)?(?:\w+\.)?" + Q +
                     r"\s*\((.*?)\)[^;()]*;", sql, re.I | re.S):
    t, cols = m.group(1), []
    tables[t] = cols
    for p in split(m.group(2)):
        if re.match(r"(CONSTRAINT\s+\w+\s+)?PRIMARY\s+KEY", p, re.I):
            for c in names(re.search(r"\((.*?)\)", p).group(1)):
                for col in cols:
                    if col[0] == c: col[2].add("PK")
        elif re.search(r"FOREIGN\s+KEY", p, re.I):
            f = re.search(r"FOREIGN\s+KEY\s*\((.*?)\)\s*REFERENCES\s+(?:\w+\.)?" + Q, p, re.I)
            if f: fks.append((t, names(f.group(1))[0], f.group(2)))
        elif re.match(r"(CONSTRAINT|UNIQUE|KEY|INDEX|CHECK|FULLTEXT)\b", p, re.I):
            continue
        else:
            c = re.match(Q + r"\s+(\w+)", p)
            if not c: continue
            flags = set()
            if re.search(r"PRIMARY\s+KEY", p, re.I): flags.add("PK")
            r = re.search(r"REFERENCES\s+(?:\w+\.)?" + Q, p, re.I)
            if r: fks.append((t, c.group(1), r.group(1)))
            cols.append([c.group(1), c.group(2), flags])

# ALTER TABLE ... FOREIGN KEY (...) REFERENCES ...
for m in re.finditer(r"ALTER\s+TABLE\s+(?:\w+\.)?" + Q + r".*?FOREIGN\s+KEY\s*\((.*?)\)\s*REFERENCES\s+(?:\w+\.)?" + Q,
                     sql, re.I | re.S):
    fks.append((m.group(1), names(m.group(2))[0], m.group(3)))

fk_cols = {(t, c) for t, c, _ in fks}

er = ["erDiagram"]
cl = ["classDiagram"]
for t, cols in tables.items():
    er.append(f"  {t} {{")
    cl.append(f"  class {t} {{")
    for n, ty, fl in cols:
        fl = set(fl) | ({"FK"} if (t, n) in fk_cols else set())
        er.append(f"    {ty.lower()} {n} {','.join(sorted(fl))}".rstrip())
        cl.append(f"    +{ty.lower()} {n}")
    er.append("  }")
    cl.append("  }")
for t, c, ref in fks:
    er.append(f'  {ref} ||--o{{ {t} : "{c}"')
    cl.append(f'  {ref} "1" <-- "*" {t} : {c}')

open("er.mmd", "w", encoding="utf-8").write("\n".join(er))
open("class.mmd", "w", encoding="utf-8").write("\n".join(cl))
print(f"Таблиц: {len(tables)}, связей: {len(fks)} -> er.mmd, class.mmd")
