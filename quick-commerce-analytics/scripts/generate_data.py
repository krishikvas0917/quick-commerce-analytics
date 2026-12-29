"""Generate reproducible fictional quick-commerce records. Python 3.9+, stdlib only."""
import csv
import random
from datetime import date, timedelta
from pathlib import Path
from collections import defaultdict

ROOT=Path(__file__).resolve().parents[1]
DATA=ROOT/'data'
DATA.mkdir(exist_ok=True)
R=random.Random(9042025)
START=date(2025,1,1)
END=date(2025,12,31)
CITIES=['Delhi','Noida','Gurugram','Mumbai','Bengaluru','Hyderabad']
CITY_WEIGHTS=[18,12,14,20,22,14]
CATEGORIES={
'Fresh Produce':(['Apple','Banana','Tomato','Potato','Onion','Carrot','Cucumber','Spinach','Mango','Orange'],[18,45,105]),
'Dairy & Eggs':(['Milk','Curd','Paneer','Butter','Cheese','Eggs','Yogurt','Cream','Lassi','Buttermilk'],[30,90,240]),
'Staples':(['Rice','Atta','Dal','Sugar','Salt','Poha','Oats','Besan','Suji','Cooking Oil'],[40,145,450]),
'Snacks':(['Chips','Cookies','Namkeen','Crackers','Popcorn','Chocolate','Nuts','Trail Mix','Wafer','Pretzels'],[15,65,185]),
'Beverages':(['Juice','Soda','Water','Tea','Coffee','Iced Tea','Lemonade','Energy Drink','Coconut Water','Milkshake'],[20,60,160]),
'Personal Care':(['Soap','Shampoo','Toothpaste','Face Wash','Hand Wash','Lotion','Hair Oil','Deodorant','Sanitizer','Body Wash'],[45,125,320]),
'Home Care':(['Detergent','Dishwash','Floor Cleaner','Toilet Cleaner','Tissues','Garbage Bags','Scrub Pads','Glass Cleaner','Laundry Bar','Air Freshener'],[30,105,280]),
'Frozen Foods':(['Peas','Corn','Fries','Mixed Vegetables','Paratha','Nuggets','Ice Cream','Momos','Pizza','Spring Rolls'],[50,150,330]),
'Bakery':(['Bread','Buns','Pav','Rusk','Muffins','Cake','Croissant','Bagel','Wraps','Pita'],[25,65,160]),
'Baby & Pet Care':(['Baby Wipes','Baby Soap','Baby Cereal','Diapers','Baby Lotion','Dog Food','Cat Food','Pet Treats','Pet Shampoo','Pet Pads'],[55,170,480])}
CAT_WEIGHTS=[17,18,12,15,12,7,6,5,6,2]
BRANDS=['Aster','Nova','River','Meadow','Cedar','Harvest','Mosaic','Orchard','Haven','Saffron']

def csvwrite(name,columns,rows):
    with (DATA/(name+'.csv')).open('w',encoding='utf-8',newline='') as f:
        w=csv.writer(f,lineterminator='\n'); w.writerow(columns); w.writerows(rows)
def money(paise): return f'{paise//100}.{paise%100:02d}'
def dt(d): return str(d)
def choice(v,w): return R.choices(v,weights=w,k=1)[0]
def randday(a,b): return a+timedelta(days=R.randint(0,(b-a).days))

stores=[]; store_by_city=defaultdict(list); store_quality={}
for ci,city in enumerate(CITIES):
    for k in range(5):
        sid=ci*5+k+1
        stores.append((sid,f'{city} Hub {k+1:02d}',city,['Central','North','South','East','West'][k],choice([15,20],[80,20])))
        store_by_city[city].append(sid); store_quality[sid]=R.uniform(-2.8,4.8)
csvwrite('stores',['store_id','store_name','city','zone','promise_minutes'],stores)

products=[]; catalog={}; pids_by_category=defaultdict(list)
for cat,(families,prices) in CATEGORIES.items():
    for family in families:
        for variant in range(10):
            pid=len(products)+1
            brand=BRANDS[variant]
            price=round(R.triangular(prices[0],prices[2],prices[1])*100/100)*100
            cost=round(price*R.uniform(.53,.86))
            products.append((pid,f'{brand} {family}',cat,brand,money(price),money(cost)))
            catalog[pid]=(price,cost); pids_by_category[cat].append(pid)
csvwrite('products',['product_id','product_name','category','brand','list_price','unit_cost'],products)

customers=[]; customer_city={}; joins={}; loyalty={}; weights=[]
for cid in range(1,10001):
    city=choice(CITIES,CITY_WEIGHTS)
    joined=randday(date(2024,1,1),date(2025,10,31))
    member=choice(['Member','Non-member'],[24,76])
    acq=choice(['Organic','Referral','Paid Search','Social','Partner'],[31,24,19,17,9])
    customers.append((cid,city,dt(joined),member,acq))
    customer_city[cid]=city; joins[cid]=joined; loyalty[cid]=member
    weights.append(R.lognormvariate(0,.9)*(1.45 if member=='Member' else 1))
csvwrite('customers',['customer_id','city','signup_date','membership','acquisition_channel'],customers)

# Exactly 150,000 distinct item lines, varying basket size (1–5).
basket_sizes=[i for i in range(1,6) for _ in range(10000)]; R.shuffle(basket_sizes)
month_weights=[6,6,7,7,8,8,8,9,9,11,10,11]
month_days=[START+timedelta(days=i) for i in range(365)]
date_weights=[month_weights[d.month-1]*(1.18 if d.weekday()>=5 else 1) for d in month_days]
# Draw order dates first and sort to create chronological order IDs.
order_dates=sorted(R.choices(month_days,weights=date_weights,k=50000))
eligible_cache={}
for m in range(1,13):
    eligible=[c for c in range(1,10001) if joins[c]<=date(2025,m,1)]
    eligible_cache[m]=(eligible,[weights[c-1] for c in eligible])
# Precompute customer draws per month in bulk for speed.
draws={}
for m in range(1,13):
    ids,ws=eligible_cache[m]
    draws[m]=iter(R.choices(ids,weights=ws,k=sum(d.month==m for d in order_dates)))
orders=[]; items=[]; deliveries=[]; payments=[]
sales_units=defaultdict(int)
methods=['UPI','Card','Wallet','Cash on Delivery']
for oid,(day,n_items) in enumerate(zip(order_dates,basket_sizes),1):
    cid=next(draws[day.month]); sid=R.choice(store_by_city[customer_city[cid]])
    hour=choice(list(range(7,24)),[3,4,6,5,4,4,5,5,5,5,6,8,10,10,8,6,3])
    status=choice(['Delivered','Cancelled'],[95,5])
    reason='' if status=='Delivered' else choice(['Customer request','Item unavailable','Payment failure','Store capacity'],[40,28,20,12])
    net=0; used=set()
    for _ in range(n_items):
        cat=choice(list(CATEGORIES),CAT_WEIGHTS)
        pid=R.choice(pids_by_category[cat])
        while pid in used: pid=R.choice(pids_by_category[cat])
        used.add(pid)
        qty=choice([1,2,3,4],[72,20,6,2])
        price,cost=catalog[pid]
        pct=choice([0,5,10,15,20],[50,18,19,9,4])
        disc=round(qty*price*pct/100)
        net+=qty*price-disc
        items.append((len(items)+1,oid,pid,qty,money(price),money(cost),money(disc)))
        if status=='Delivered': sales_units[sid,pid]+=qty
    fee=0 if net>=49900 or loyalty[cid]=='Member' else choice([1900,2900,3900],[30,55,15])
    total=net+fee
    orders.append((oid,cid,sid,dt(day),hour,status,reason,money(net),money(fee),money(total)))
    promise=stores[sid-1][-1]
    if status=='Delivered':
        peak=hour in [8,9,18,19,20,21]
        duration=max(7,int(round(R.gauss(13.8+store_quality[sid]+(3.4 if peak else 0)+(1.0 if day.weekday()>=5 else 0),4.1))))
        duration=min(55,duration); rider_cost=round((24+duration*.63+R.uniform(0,8))*100)
        deliveries.append((oid,oid,'Delivered',promise,duration,money(rider_cost)))
        # Seed infrequent under-capture exceptions to make finance reconciliation meaningful.
        captured=total-(choice([100,200,500,1000],[40,30,20,10]) if R.random()<.004 else 0)
        payment_status='Settled'; refund=0
    else:
        deliveries.append((oid,oid,'Cancelled',promise,'',money(0)))
        payment_status=choice(['Refunded','Failed'],[65,35])
        captured=total if payment_status=='Refunded' else 0; refund=captured
    method=choice(methods,[58,23,8,11])
    payments.append((oid,oid,method,payment_status,money(captured),money(refund)))
csvwrite('orders',['order_id','customer_id','store_id','order_date','order_hour','order_status','cancel_reason','item_total','delivery_fee','order_total'],orders)
csvwrite('order_items',['item_id','order_id','product_id','quantity','unit_price','unit_cost','line_discount'],items)
csvwrite('deliveries',['delivery_id','order_id','delivery_status','promised_minutes','actual_minutes','rider_cost'],deliveries)
csvwrite('payments',['payment_id','order_id','payment_method','payment_status','captured_amount','refunded_amount'],payments)
inventory=[]
for sid in range(1,31):
    for pid in range(1,1001):
        units=sales_units[sid,pid]
        reorder=max(3,round(units/7)+R.randint(2,12))
        stock=max(0,round(reorder*R.uniform(.35,3.0)))
        if R.random()<.035: stock=0
        inventory.append((sid,pid,'2025-12-31',stock,reorder))
csvwrite('inventory',['store_id','product_id','snapshot_date','stock_on_hand','reorder_point'],inventory)
for name,rows in [('customers',customers),('stores',stores),('products',products),('orders',orders),('order_items',items),('deliveries',deliveries),('payments',payments),('inventory',inventory)]:
    print(f'{name:14} {len(rows):>8,}')
