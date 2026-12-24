import hashlib,importlib.util,json,re,subprocess,sys
from pathlib import Path
ROOT=Path.home()/'Documents/DisasterEvolution'
ART=ROOT/'Depth-Study/icon-revisions/train-rocket'
paths={'Train':ART/'Train_Revisado.png','Rocket':ART/'Rocket_Aletas_Corrigidas.png'}
old={'Train':'98066647448910','Rocket':'86146582673523'}
journal=ART/'private_icon_uploads.json'
mode=sys.argv[1]
sp=importlib.util.spec_from_file_location('batch',ROOT/'.work/model-art/approved-props/review-r2/roblox-batch/Import_Approved_Batches.py')
m=importlib.util.module_from_spec(sp);sp.loader.exec_module(m)
m.proc=subprocess.Popen([str(m.EXE)],stdin=subprocess.PIPE,stdout=subprocess.PIPE,stderr=subprocess.DEVNULL,text=True,encoding='utf8')
m.n=0
def cloud(p):
 p['studio_id']=m.sid
 body=m.reply(m.tool('open_cloud_invoke',p))
 head,raw=body.split('\n\n',1)
 if not re.search(r' -> (200|201|202)(?:\s|$)',head):
  raise RuntimeError(body)
 return json.loads(raw)
m.api=cloud
def save(d):m.sw(journal,d)
try:
 m.rpc('initialize',{'protocolVersion':'2024-11-05','capabilities':{},'clientInfo':{'name':'DERevisedIcons','version':'1.0'}})
 m.rpc('notifications/initialized',notify=True)
 m.sid=m.state()['id']
 assert m.run_lua('return tostring(game.CreatorId)')=='468632439'
 rec=m.read(journal) if journal.exists() else {}
 for key,p in paths.items():
  raw=p.read_bytes()
  assert raw[:8]==b'\x89PNG\r\n\x1a\n' and int.from_bytes(raw[16:20],'big')==256 and int.from_bytes(raw[20:24],'big')==256
  sha=hashlib.sha256(raw).hexdigest()
  if key in rec:assert rec[key]['sha256']==sha
  if mode=='upload':
   if key in rec:
    assert rec[key].get('op'),'Prior upload uncertain: do not submit twice'
    print('Already submitted',key,flush=True);continue
   rec[key]={'sha256':sha};save(rec)
   data=m.api({'method':'POST','endpoint':'/assets/v1/assets','scopes':['asset:read','asset:write'],
      'files':[{'name':'fileContent','path':str(p),'contentType':'image/png'}],
      'body':json.dumps({'request':{'assetType':'Decal','displayName':'DE '+key+' Revised','description':'Private test icon for Disaster Evolution.',
      'creationContext':{'creator':{'userId':'468632439'},'expectedPrice':0},'isOpenUse':False}})})
   rec[key]['op']=data['path'];save(rec);print('Uploaded',key,flush=True)
  else:
   status=m.api({'method':'GET','endpoint':'/assets/v1/'+rec[key]['op'],'scopes':['asset:read']})
   if not status.get('done'):
    print('Pending',key,flush=True);continue
   response=status.get('response') or {}
   if response.get('moderationResult',{}).get('moderationState')!='Approved':
    print('Pending moderation',key,flush=True);continue
   aid=str(response['assetId']);assert aid.isdigit()
   lua=r"""
   local asset=game:GetService("InsertService"):LoadAsset(%s)
   local decal=assert(asset:FindFirstChildWhichIsA("Decal",true),"Decal missing")
   local source=decal.Texture
   local label=Instance.new("ImageLabel")
   label.Image=source
   local state=nil
   game:GetService("ContentProvider"):PreloadAsync({label},function(_,status)
     state=status.Name
   end)
   asset:Destroy();label:Destroy()
   return game:GetService("HttpService"):JSONEncode({uri=source,state=state})
   """ % aid
   result=json.loads(m.run_lua(lua,65))
   assert re.fullmatch(r'rbxassetid://\d+',result['uri']) and result['state']=='Success',result
   rec[key].update({'assetId':aid,'uri':result['uri'],'loaded':True});save(rec)
   print('Verified',key,result,flush=True)
 if mode=='apply':
  assert rec.keys()==old.keys() and all(x.get('loaded') for x in rec.values()),'Wait for both icons'
  cfg=ROOT/'src/shared/Config/WindConfig.luau'
  raw=cfg.read_bytes()
  for key,aid in old.items():
    pattern=rb'(Id = "'+key.encode()+rb'",\r?\n\s*Icon = ")rbxassetid://'+aid.encode()+rb'(")'
    raw,n=re.subn(pattern,lambda x:x[1]+rec[key]['uri'].encode()+x[2],raw)
    if n==0:
      assert b'Id = "'+key.encode()+b'",' in raw and rec[key]['uri'].encode() in raw
    else:assert n==1
  if raw!=cfg.read_bytes():cfg.write_bytes(raw)
  print('Only Train and Rocket icons remapped; 3D left unchanged.',flush=True)
finally:m.proc.terminate()

