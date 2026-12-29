"""Every Dart file of the tag exists once, equal except import addresses that still reach the same file."""
import re,os,subprocess,sys,posixpath as pp
TAG='pre-monorepo'
def git(*a): return subprocess.run(['git',*a],capture_output=True,check=True).stdout
PK={'boraq_project':'apps/admin','boraq_super_admin':'apps/super_admin','boraq_assistant':'apps/assistant','boraq_customer':'apps/customer','boraq_shared':'packages/boraq_shared','boraq_test_support':'packages/boraq_test_support'}
ROOTS=[r for r in PK.values() if os.path.isdir(r)]
old={}
files=[f for f in git('ls-tree','-r','--name-only',TAG,'lib','test').decode().split('\n') if f]
cat=subprocess.run(['git','cat-file','--batch'],input='\n'.join(f'{TAG}:{f}' for f in files).encode(),capture_output=True).stdout
i=0
for f in files:
    j=cat.index(b'\n',i); n=int(cat[i:j].split()[-1]); old[f]=cat[j+1:j+1+n].decode().replace('\r\n','\n'); i=j+2+n
new={}; dup=[]
for r in ROOTS:
    for d,ds,fs in os.walk(r):
        ds[:]=[x for x in ds if x not in('.dart_tool','build','android','ios','macos','linux','windows','web')]
        for f in fs:
            if not f.endswith('.dart'): continue
            p=pp.join(d.replace('\\','/'),f); rel=p[len(r)+1:]
            log='test/support/'+rel[4:] if r.endswith('test_support') else rel
            if rel=='lib/main.dart' and r!='apps/admin': log=f'lib/main_{r[5:]}.dart' # renamed by the user
            if log in new: dup.append((log,p,new[log][0]))
            new[log]=(p,open(p,encoding='utf8').read())
R=re.compile(r"^(\s*(?:import|export|part)\s+)'([^']+)'",re.M)
bad=[]
def logical(f,u,now):
    if u.startswith('package:'):
        n,rest=u[8:].split('/',1)
        if n=='boraq_test_support': return 'test/support/'+rest
        if n in PK:
            if now and not os.path.exists(f'{PK[n]}/lib/{rest}'): bad.append((f,'missing target',u))
            return 'lib/'+rest
        return u
    if ':' in u: return u
    if now and not os.path.exists(pp.normpath(pp.join(pp.dirname(new[f][0]),u))): bad.append((f,'missing target',u))
    return pp.normpath(pp.join(pp.dirname(f),u))
D=re.compile(r"^(?:import|export|part)\b[^;]*;\n+",re.M)
def norm(f,s,now):
    # The formatter wraps long import lines and separates import groups with blank lines.
    s=R.sub(lambda m:f"{m[1]}'{logical(f,m[2],now)}'",s)
    return D.sub(lambda m:' '.join(m[0].split())+'\n',s)
miss=[f for f in old if f not in new]; extra=[f for f in new if f not in old]
diff=[f for f in old if f in new and norm(f,old[f],0)!=norm(f,new[f][1],1)]
moved=sum(1 for f in old if f in new and old[f]!=new[f][1])
same=not git('diff',TAG,'--','supabase').strip()
print(f'{len(old)} files; {moved} with changed imports; missing={miss} extra={extra} duplicated={dup} other changes={diff} broken={bad[:10]}; supabase identical={same}')
import difflib
for f in diff[:6]: print(f,*[l for l in difflib.unified_diff(norm(f,old[f],0).split('\n'),norm(f,new[f][1],1).split('\n'),lineterm='',n=0)][2:20],sep='\n  ')
def vers(s): return dict(re.findall(r'^  (\S+):\n(?:    .*\n|      .*\n)*?    version: "(.+)"',s,re.M))
a=vers(git('show',TAG+':pubspec.lock').decode().replace('\r\n','\n')); b=vers(open('pubspec.lock').read())
print('lock versions changed:',{k:(a.get(k),b.get(k)) for k in set(a)|set(b) if a.get(k)!=b.get(k)}, len(b))
sys.exit(bool(miss or dup or bad or not same))
