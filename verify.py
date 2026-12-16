"""Reconcile Power BI inputs with the frozen Milestone 3 star."""
from pathlib import Path
import duckdb
from decimal import Decimal
root=Path(__file__).resolve().parent
db=duckdb.connect(str(root/'metroeats.duckdb'),read_only=True)
for name in ['fct_order_lines','dim_menu_item','dim_date','dim_restaurant']:
    db.execute(f'create temp view bi_{name} as select * from '+db.read_csv(str(root/'dashboard/star'/f'{name}.csv'),header=True).sql_query().split('FROM ',1)[1])
summary="""select count(*),count(distinct order_id),round(sum(gross_amount),2),
round(sum(comparison),2),round(sum(flagged),2)
from bi_fct_order_lines join bi_dim_date using(date_key)
join bi_dim_menu_item using(item_key) join bi_dim_restaurant using(restaurant_key)"""
for cond,expected in [('',(4039,2113,150019.10,78722.27,71296.83)),(" where cuisine='salads'",(466,240,21113.50,8976.10,12137.40))]:
    result=db.sql(summary+cond).fetchone()
    print(cond or 'All cuisines',result)
    assert all(y is None or Decimal(str(x))==Decimal(str(y)) for x,y in zip(result,expected))
assert not db.sql("""select * from bi_fct_order_lines where round(comparison+flagged,2)<>gross_amount""").fetchall()
assert db.sql("""select count(*) from fct_order_lines f full join bi_fct_order_lines b using(order_line_key)
where (coalesce(f.order_status='delivered' and f.date_key between 20240101 and 20241231,false) <> (b.order_id is not null))
or (b.order_id is not null and (b.gross_amount<>f.gross_amount or b.order_id<>f.order_id or b.date_key<>f.date_key or b.item_key<>f.item_key or b.restaurant_key<>f.restaurant_key))""").fetchone()[0]==0
for i,q in enumerate((root/'sql/analytical_queries.sql').read_text(encoding='utf-8-sig').split(';'),1):
    if q.strip():
        result=db.sql(q)
        print('Q',i,len(result.fetchall()))
        result.write_csv(str(root/'evidence'/f'Q{i}.csv'),header=True)
print('Dashboard totals reconciled')


