"""Check every dataset row, execute 32 portable analytical queries in SQLite, export results.
MySQL-specific CSV loader and EXPLAIN are not exercised by this offline test.
"""
from pathlib import Path
import csv, re, sqlite3, json, sys
from decimal import Decimal
ROOT=Path(__file__).resolve().parents[1]
TABLE_COUNTS={'customers':10000,'stores':30,'products':1000,'orders':50000,
              'order_items':150000,'deliveries':50000,'payments':50000,'inventory':30000}
db=sqlite3.connect(':memory:')
db.execute('PRAGMA foreign_keys=ON')
def portable(path):
    return re.sub(r'(?im)^\s*(?:CREATE DATABASE|USE)\b[^;]*;\s*','',path.read_text())
def export(cursor,path):
    rows=cursor.fetchall()
    columns=[x[0] for x in cursor.description]
    with path.open('w',encoding='utf-8',newline='') as f:
        writer=csv.writer(f,lineterminator='\n'); writer.writerow(columns); writer.writerows(rows)
    return rows
db.executescript(portable(ROOT/'sql/01_schema.sql'))
for name,expected in TABLE_COUNTS.items():
    with (ROOT/'data'/f'{name}.csv').open(newline='',encoding='utf-8') as f:
        reader=csv.reader(f); columns=next(reader)
        db.executemany(f"INSERT INTO {name} ({','.join(columns)}) VALUES ({','.join('?' for _ in columns)})",
                      ([None if x=='' else x for x in r] for r in reader))
    got=db.execute(f'SELECT COUNT(*) FROM {name}').fetchone()[0]
    assert got==expected,(name,got,expected)
assert db.execute('PRAGMA foreign_key_check').fetchall()==[]
db.executescript(portable(ROOT/'sql/03_views.sql'))
indexes=portable(ROOT/'sql/04_indexes.sql').split('EXPLAIN')[0]
db.executescript(indexes)
out=ROOT/'outputs'; out.mkdir(exist_ok=True)
checks=export(db.execute(portable(ROOT/'sql/05_quality_checks.sql')),out/'quality_checks.csv')
assert all(count==0 for _,count in checks),checks
assert db.execute('SELECT COUNT(*) FROM v_order_financials').fetchone()[0]==50000
# exact cents validation on loaded CSV text
with (ROOT/'data/orders.csv').open() as f:
    delivered=sum((Decimal(r['order_total']) for r in csv.DictReader(f) if r['order_status']=='Delivered'),Decimal(0))
manifest=[]
for path in sorted((ROOT/'queries').glob('*.sql')):
    raw=path.read_text()
    sections=re.split(r'(?m)^-- Q(\d{2}) ([a-z_]+) \| (.+)\n',raw)
    for i in range(1,len(sections),4):
        number,slug,title,sql=sections[i:i+4]
        cursor=db.execute(sql.strip())
        rows=export(cursor,out/f'q{number}_{slug}.csv')
        assert rows,(number,'empty result')
        manifest.append({'query':f'Q{number}','name':slug,'business_question':title,'rows':len(rows)})
        if number=='01': assert abs(Decimal(str(rows[0][5]))-delivered)<Decimal('0.01')
        print(f'PASS Q{number} {slug}: {len(rows)} rows')
assert len(manifest)==32
with (out/'query_manifest.csv').open('w',newline='') as f:
    writer=csv.DictWriter(f,fieldnames=manifest[0].keys());writer.writeheader();writer.writerows(manifest)
report={'total_source_rows':sum(TABLE_COUNTS.values()),'counts':TABLE_COUNTS,'quality_checks_passed':len(checks),
        'analytics_queries_passed':len(manifest),'engine':'SQLite '+sqlite3.sqlite_version,
        'mysql_native_runtime_tested':False,'delivered_order_revenue_inr':str(delivered)}
(ROOT/'outputs'/'validation_report.json').write_text(json.dumps(report,indent=2)+'\n')
print(json.dumps(report,indent=2))
