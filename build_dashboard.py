from pathlib import Path
import duckdb,json,uuid
root=Path(__file__).resolve().parent
out=root/'dashboard'
data=out/'star'
data.mkdir(parents=True,exist_ok=True)
con=duckdb.connect(str(root/'metroeats.duckdb'),read_only=True)
def dump(p,obj):
    path=out/p
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text(json.dumps(obj,indent=2),encoding='utf8')
def uid():return str(uuid.uuid4())
model='MetroEats.SemanticModel'
report='MetroEats.Report'
dump('MetroEats.pbip',dict(version='1.0',artifacts=[dict(report=dict(path=report))],settings=dict(enableAutoRecovery=True)))
dump(report+'/definition.pbir',dict(version='1.0',datasetReference=dict(byPath=dict(path='../'+model))))
dump(model+'/definition.pbism',dict(version='1.0',settings={}))
tables=[]
rels=[]
fact='fct_order_lines'
fields={fact:"order_line_key,order_id,date_key,restaurant_key,item_key,gross_amount,case when quantity_review_flag then 0 else gross_amount end as comparison,case when quantity_review_flag then gross_amount else 0 end as flagged",'dim_restaurant':'restaurant_key,cuisine,restaurant_name','dim_menu_item':'item_key,item_category','dim_date':"date_key,month_number,month_name"}
for name,cols in fields.items():
    where=" where order_status='delivered' and date_key between 20240101 and 20241231" if name==fact else ''
    q=con.sql(f'select {cols} from {name}'+where)
    q.write_csv(str(data/(name+'.csv')),header=True)
    columns=[]
    types=[]
    for col,t in zip(q.columns,q.types):
        typ='string' if str(t)=='VARCHAR' else 'decimal' if 'DECIMAL' in str(t) else 'int64'
        columns.append(dict(name=col,dataType=typ,sourceColumn=col,summarizeBy='none'))
        if col=='month_name':columns[-1]['sortByColumn']='month_number'
        types.append('{"'+col+'", '+dict(string='type text',decimal='Currency.Type',int64='Int64.Type')[typ]+'}')
    expr='let Source = Csv.Document(File.Contents(StarFolder & "\\'+name+'.csv"),[Delimiter=",",Encoding=65001,QuoteStyle=QuoteStyle.Csv]), Headers = Table.PromoteHeaders(Source,[PromoteAllScalars=true]) in Table.TransformColumnTypes(Headers,{'+','.join(types)+'},"en-US")'
    table=dict(name=name,columns=columns,partitions=[dict(name=name,mode='import',source=dict(type='m',expression=expr))])
    if name==fact:
        table['measures']=[dict(name=n,expression=e,formatString=f) for n,e,f in [
        ('Reported','SUM(fct_order_lines[gross_amount])','$#,0.00'),('Without 99','SUM(fct_order_lines[comparison])','$#,0.00'),('Flagged sales','SUM(fct_order_lines[flagged])','$#,0.00'),('Share flagged','DIVIDE([Flagged sales], [Reported])','0.0%'),('Orders','DISTINCTCOUNT(fct_order_lines[order_id])','#,0')]]
    else:
        key=q.columns[0]
        rels.append(dict(name=uid(),fromTable=fact,fromColumn=key,toTable=name,toColumn=key))
    tables.append(table)
dump(model+'/model.bim',dict(name='MetroEats',compatibilityLevel=1567,model=dict(culture='en-US',defaultPowerBIDataSourceVersion='powerBI_V3',expressions=[dict(name='StarFolder',kind='m',expression='"'+str(data)+'" meta [IsParameterQuery=true, Type="Text", IsParameterQueryRequired=true]')],tables=tables,relationships=rels)))
def lit(v):return dict(expr=dict(Literal=dict(Value=v)))
def visual(kind,title,x,y,w,h,dim=None,measures=()):
    refs={}
    proj={}
    sels=[]
    def add(name,col,role,typ):
        alias=refs.setdefault(name,'t'+str(len(refs)))
        ref=name+'.'+col
        proj.setdefault(role,[]).append(dict(queryRef=ref))
        sels.append({typ:dict(Expression=dict(SourceRef=dict(Source=alias)),Property=col),'Name':ref,'NativeReferenceName':col})
    if dim:add(*dim,'Values' if kind=='slicer' else 'Category','Column')
    for measure in measures:add(fact,measure,'Values' if kind=='card' else 'Y','Measure')
    query=dict(Version=2,From=[dict(Name=a,Entity=t,Type=0) for t,a in refs.items()],Select=sels)
    if dim and measures:
        s=sels[0 if kind=='lineChart' else -1]
        query['OrderBy']=[dict(Direction=1 if kind=='lineChart' else 2,Expression={k:v for k,v in s.items() if k in ['Column','Measure']})]
    single=dict(visualType=kind,projections=proj,prototypeQuery=query,drillFilterOtherVisuals=True,vcObjects=dict(title=[dict(properties=dict(show=lit('true'),text=lit("'"+title+"'"),fontSize=lit('13D')))]))
    if kind=='card':single['objects']=dict(categoryLabels=[dict(properties=dict(show=lit('false')))],labels=[dict(properties=dict(labelDisplayUnits=lit('1D'),fontSize=lit('27D')))])
    i=len(vis)
    pos=dict(x=x,y=y,z=i*1000,width=w,height=h,tabOrder=i*1000)
    config=dict(name=uid().replace('-','')[:20],layouts=[dict(id=0,position=pos)],singleVisual=single)
    vis.append(dict(**pos,config=json.dumps(config),filters='[]'))
vis=[]
visual('slicer','Filter by cuisine',12,12,203,687,('dim_restaurant','cuisine'))
for i,(m,title) in enumerate(zip(['Reported','Without 99','Share flagged','Orders'],['2024 delivered gross','Without quantity 99','Sales from 99 lines','Delivered orders'])):
    visual('card',title,228+262*i,12,254,105,measures=[m])
visual('lineChart','When did quantity 99 lines lift monthly sales?',228,130,1040,267,('dim_date','month_name'),['Reported','Without 99'])
visual('clusteredBarChart','Which cuisines lead without those lines?',228,409,515,298,('dim_restaurant','cuisine'),['Reported','Without 99'])
visual('clusteredBarChart','Which categories need review first?',755,409,513,298,('dim_menu_item','item_category'),['Flagged sales'])
dump(report+'/report.json',dict(config=json.dumps(dict(version='5.59',activeSectionIndex=0,themeCollection=dict(baseTheme=dict(name='CY24SU10',version='5.59',type=2)),settings=dict(useStylableVisualContainerHeader=True))),sections=[dict(name='ReportSection01',displayName='MetroEats   |   Delivered sales in 2024',filters='[]',ordinal=0,visualContainers=vis,config='{}',displayOption=1,width=1280,height=720)],resourcePackages=[],layoutOptimization=0))
print(con.sql("""select item_category,sum(gross_amount) gross,sum(gross_amount) filter(where quantity_review_flag) flagged from fct_order_lines join dim_menu_item using(item_key) where order_status='delivered' and date_key between 20240101 and 20241231 group by all order by flagged desc""").fetchall())

