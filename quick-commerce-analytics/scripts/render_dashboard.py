"""Create a static executive dashboard from exported SQL result CSVs (matplotlib)."""
import csv
from pathlib import Path
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter
from matplotlib.patches import FancyBboxPatch
import numpy as np
ROOT=Path(__file__).resolve().parents[1]
def read(n):
    with next((ROOT/'outputs').glob(f'q{n:02d}_*.csv')).open() as f:
        return list(csv.DictReader(f))
k=read(1)[0]; month=read(2); city=read(4); sla=read(17); stock=read(22); recon=read(30)
repeat=read(9)[0]
bg='#111b20'; panel='#19282f'; fg='#eff6f2'; muted='#9bb0b4'; green='#76e3b2'; amber='#f8b96b'; line='#35505a'
fig=plt.figure(figsize=(15,9),dpi=160,facecolor=bg)
fig.text(.045,.955,'QUICK COMMERCE',fontsize=10,color=green,weight='bold')
fig.text(.045,.909,'Sales & Operations Intelligence',fontsize=28,color=fg,weight='bold')
fig.text(.955,.938,'JAN — DEC 2025   /   INDIA',fontsize=11,color=muted,ha='right',weight='bold')
fig.text(.955,.908,'Synthetic transaction data  •  MySQL analytics',fontsize=10,color=muted,ha='right')
def card(x,y,w,h,title,value,detail,color=green):
    box=FancyBboxPatch((x,y),w,h,boxstyle='round,pad=0.006,rounding_size=0.010',transform=fig.transFigure,
                       facecolor=panel,edgecolor=line,linewidth=1)
    fig.patches.append(box)
    fig.text(x+.012,y+h-.026,title.upper(),fontsize=9,weight='bold',color=muted)
    fig.text(x+.012,y+.039,value,fontsize=23,weight='bold',color=fg)
    fig.text(x+.012,y+.012,detail,fontsize=9,color=color)
cards=[
('Delivered revenue',f'₹{float(k["order_revenue"])/1e5:,.1f}L','Includes delivery fees'),
('Delivered orders',f'{int(k["delivered_orders"]):,}',f'{float(k["cancellation_pct"]):.1f}% cancelled'),
('Contribution',f'₹{float(k["contribution"])/1e5:,.1f}L',f'{float(k["contribution_pct"]):.1f}% margin'),
('On-time delivery',f'{100*sum(int(r["on_time_orders"]) for r in sla)/int(k["delivered_orders"]):.1f}%','Delivered orders only'),
('Repeat customers',f'{float(repeat["repeat_customer_pct"]):.1f}%','Among purchasing customers')]
for i,(title,value,detail) in enumerate(cards): card(.045+i*.183,.775,.165,.109,title,value,detail,amber if i==3 else green)
def chart(rect,title,sub):
    x,y,w,h=rect
    # Larger panel behind the actual chart.
    p=FancyBboxPatch((x,y),w,h,boxstyle='round,pad=0.006,rounding_size=0.010',transform=fig.transFigure,
                     facecolor=panel,edgecolor=line,linewidth=1,zorder=-1)
    fig.patches.append(p)
    fig.text(x+.015,y+h-.029,title,fontsize=13,color=fg,weight='bold')
    fig.text(x+.015,y+h-.051,sub,fontsize=9,color=muted)
    ax=fig.add_axes([x+.045,y+.045,w-.067,h-.116],facecolor=panel)
    ax.tick_params(colors=muted,labelsize=9,length=0)
    for s in ax.spines.values(): s.set_visible(False)
    return ax
m=chart((.045,.42,.545,.315),'Revenue trend','Delivered order revenue, ₹ lakh')
months=['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec']
vals=[float(r['revenue'])/1e5 for r in month]
m.plot(months,vals,color=green,linewidth=2.7,marker='o',markersize=4)
m.fill_between(range(12),vals,min(vals)-2,color=green,alpha=.095)
m.set_ylim(10,28); m.set_yticks([10,15,20,25]);m.grid(axis='y',color=line,alpha=.65)
m.annotate(f'₹{vals[-1]:.1f}L',xy=(11,vals[-1]),xytext=(-6,11),textcoords='offset points',ha='right',color=green,fontsize=11,weight='bold')
a=chart((.61,.42,.345,.315),'City revenue','Delivered order revenue, ₹ lakh')
city=sorted(city,key=lambda r:float(r['revenue']))
labels=[r['city'] for r in city]; vals=[float(r['revenue'])/1e5 for r in city]
a.barh(labels,vals,color=[green if v==max(vals) else '#527b7a' for v in vals],height=.53)
a.set_xlim(0,max(vals)*1.25);a.set_xticks([])
for j,v in enumerate(vals): a.text(v+.6,j,f'{v:.1f}',va='center',color=fg,fontsize=9)
# Shift axes inside panel to leave room for city names.
a.set_position([.69,.465,.24,.199])
b=chart((.045,.091,.295,.285),'Delivery SLA','On-time share by city (%)')
sla=sorted(sla,key=lambda r:float(r['on_time_pct']),reverse=True)
vals=[float(r['on_time_pct']) for r in sla]; labels=[r['city'] for r in sla]
b.barh(labels,vals,height=.55,color=[amber if v==min(vals) else '#527b7a' for v in vals])
b.set_xlim(0,65); b.set_xticks([]);b.set_position([.123,.13,.20,.169])
for j,v in enumerate(vals): b.text(v+1,j,f'{v:.1f}%',va='center',color=fg,fontsize=9)
c=chart((.36,.091,.285,.285),'Inventory risk','Out-of-stock store–SKU pairs (%)')
stock=sorted(stock,key=lambda r:float(r['stockout_pct']),reverse=True)
vals=[float(r['stockout_pct']) for r in stock];labels=[r['city'] for r in stock]
c.barh(labels,vals,height=.55,color=[amber if v==max(vals) else '#527b7a' for v in vals])
c.set_xlim(0,5.3);c.set_xticks([]);c.set_position([.437,.13,.19,.169])
for j,v in enumerate(vals): c.text(v+.07,j,f'{v:.2f}%',va='center',color=fg,fontsize=9)
d=chart((.665,.091,.29,.285),'Payment reconciliation','Monthly net collection variance (₹)')
v=[float(r['variance']) for r in recon]
d.bar(range(12),v,color=amber,width=.7)
d.set_xticks([0,2,4,6,8,10],['Jan','Mar','May','Jul','Sep','Nov']);d.set_yticks([0,40,80]);d.grid(axis='y',color=line,alpha=.55);d.set_ylim(0,90)
d.set_position([.71,.166,.22,.125])
fig.text(.68,.113,f'{sum(int(r["exception_count"]) for r in recon)} exceptions  ·  ₹{sum(v):,.0f} net variance',color=amber,fontsize=9,weight='bold')
fig.text(.045,.041,'SOURCE: query result CSVs Q01, Q02, Q04, Q09, Q17, Q22, Q30  •  INR  •  L = lakh',fontsize=9,color=muted)
fig.text(.955,.041,'Synthetic data — not a real company report',fontsize=9,color=muted,ha='right')
(ROOT/'assets').mkdir(exist_ok=True)
fig.savefig(ROOT/'assets'/'executive_dashboard.png',facecolor=bg,bbox_inches=None)
plt.close(fig)
