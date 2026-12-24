#!/usr/bin/env python3
import os
import pandas as pd, numpy as np
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle
import render as R
HERE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT,PRE=os.path.join(HERE,'output'),os.path.join(HERE,'previews'); os.makedirs(PRE,exist_ok=True)
R.setup()
SRC='Source: Microsoft AdventureWorks DW sample warehouse (public sample data), FactInternetSales 60,398 lines, 2010-2014, extract pulled 24 Dec 2026. Portfolio project on public sample data.'
y=pd.read_csv(f'{OUT}/yearly.csv'); y=y[(y.year_no>=2011)&(y.year_no<=2013)]; t=pd.read_csv(f'{OUT}/territory.csv'); c=pd.read_csv(f'{OUT}/category.csv'); m=pd.read_csv(f'{OUT}/model_checks.csv')
fig,ax=plt.subplots(figsize=(12.6,6.2))
ax.bar(y.year_no.astype(str), y.revenue/1e6, color=R.TEAL, width=0.55)
for x,v in zip(y.year_no.astype(str), y.revenue/1e6):
    ax.text(x, v+0.25, f'${v:.2f}M', ha='center', fontsize=9.6, color='#33444F')
ax.set_ylabel('Revenue ($m)'); ax.set_ylim(0, max(y.revenue/1e6)*1.28)
ax2=ax.twinx(); ax2.plot(y.year_no.astype(str), y.margin_pct, color=R.AMBER, marker='o', linewidth=2.2)
ax2.set_ylabel('Gross margin (%)', color=R.AMBER); ax2.tick_params(axis='y', colors=R.AMBER)
ax2.set_ylim(30,50); ax2.spines['right'].set_visible(True); ax2.spines['right'].set_color(R.AMBER); ax2.spines['top'].set_visible(False)
for x,v in zip(y.year_no.astype(str), y.margin_pct):
    ax2.annotate(f'{v:.1f}%',(x,v),textcoords='offset points',xytext=(0,10),ha='center',fontsize=8.8,color=R.AMBER)
R.frame(ax)
R.titles(fig,'2013 is the year, and margin barely moves','Revenue $16.35m in 2013 against $5.84m in 2012 and $7.08m in 2011; gross margin holds between 40% and 42%. 2010 and 2014 are partial years and are excluded.',SRC)
R.save(fig,f'{PRE}/01_revenue_by_year.png')

tt=t.sort_values('revenue')
fig,ax=plt.subplots(figsize=(12.4,6.2))
cols=[R.NAVY if g=='North America' else R.TEAL if g=='Europe' else R.AMBER for g in tt.territory_group]
ax.barh(tt.territory, tt.revenue/1e6, color=cols, height=0.62)
for i,(v,mp) in enumerate(zip(tt.revenue/1e6, tt.margin_pct)):
    ax.text(v+0.08,i,f'${v:.2f}M   {mp:.1f}% margin',va='center',fontsize=8.8,color='#4A5A66')
ax.set_xlabel('Revenue ($m)'); ax.set_xlim(0, max(tt.revenue/1e6)*1.32)
R.frame(ax,ygrid=False); ax.xaxis.grid(True,color=R.LIGHT); ax.set_axisbelow(True)
R.titles(fig,'Australia is the largest single territory','Australia $9.06m at 40.7% margin - twice the size of Southwest, which earns a slightly better 41.5%.',SRC)
R.save(fig,f'{PRE}/02_territory.png')

cc=c.sort_values('revenue')
fig,ax=plt.subplots(figsize=(12.2,5.6))
ax.barh(cc.category, cc.revenue/1e6, color=[R.TEAL,R.NAVY,R.AMBER][:len(cc)], height=0.55)
for i,(v,mp,u) in enumerate(zip(cc.revenue/1e6, cc.margin_pct, cc.units)):
    ax.text(v+0.08,i,f'${v:.2f}M   {mp:.1f}% margin   {u:,.0f} units',va='center',fontsize=9.0,color='#4A5A66')
ax.set_xlabel('Revenue ($m)'); ax.set_xlim(0,max(cc.revenue/1e6)*1.35)
R.frame(ax,ygrid=False); ax.xaxis.grid(True,color=R.LIGHT); ax.set_axisbelow(True)
R.titles(fig,'Components outsell Bikes and carry the lower margin','$14.52m of Components at 38.1% against $9.95m of Bikes at 45.3%: the volume category is not the margin category.',SRC)
R.save(fig,f'{PRE}/03_category.png')

fig=plt.figure(figsize=(13.0,5.4)); ax=fig.add_axes([0.03,0.04,0.94,0.76]); ax.axis('off')
ax.text(0.0,0.97,'Check',fontsize=9.6,fontweight='bold',color=R.NAVY,transform=ax.transAxes)
ax.text(0.09,0.97,'What it proves',fontsize=9.6,fontweight='bold',color=R.NAVY,transform=ax.transAxes)
ax.text(0.82,0.97,'Status',fontsize=9.6,fontweight='bold',color=R.NAVY,transform=ax.transAxes)
yy=0.88
for r in m.itertuples():
    ax.text(0.0,yy,r.check_id,fontsize=8.8,color='#33444F',transform=ax.transAxes)
    ax.text(0.09,yy,r.test_name[:96],fontsize=8.8,color='#33444F',transform=ax.transAxes)
    ax.text(0.82,yy,r.status,fontsize=8.8,fontweight='bold',color=R.GREEN if r.status=='PASS' else R.AMBER,transform=ax.transAxes)
    ax.plot([0,1],[yy-0.028,yy-0.028],color='#E7EBEE',linewidth=0.8,transform=ax.transAxes)
    yy-=0.066
R.titles(fig,'Dimensional model check: 10 pass, 3 warn, 0 fail','Grain, referential integrity, arithmetic and date keys all hold. The three warnings are real structural gaps, not defects to hide.',SRC)
R.save(fig,f'{PRE}/04_model_check.png')
print('rendered 4 previews')
