import re,glob,os,sys
def stat(f):
    t=open(f).read(); d={}
    for m in re.finditer(r'^\s+(\S+)\s+(\d+)\s*$',t,re.M): d[m.group(1)]=d.get(m.group(1),0)+int(m.group(2))
    return d
def summ(f):
    d=stat(f); a=os.path.basename(f).split('_')[0]
    ram=sum(v for k,v in d.items() if re.search('RAM|M10K|MLAB|DP16|TRELLIS_DPR',k))
    if a=='xc7': L=sum(v for k,v in d.items() if re.match(r'LUT\d$',k)); ex=dict(carry=d.get('CARRY4',0),f7=d.get('MUXF7',0),f8=d.get('MUXF8',0))
    elif a=='ecp5': L=d.get('LUT4',0); ex=dict(ccu2=d.get('CCU2C',0),pfumx=d.get('PFUMX',0),l6=d.get('L6MUX21',0))
    else:
        L=sum(v for k,v in d.items() if k.startswith('MISTRAL_ALUT') and k!='MISTRAL_ALUT_ARITH')
        ar=d.get('MISTRAL_ALUT_ARITH',0)
        alm=d.get('MISTRAL_ALUT6',0)+(sum(d.get('MISTRAL_ALUT%d'%i,0) for i in (2,3,4,5))+1)//2+(ar+1)//2
        ex=dict(arith=ar,alut6=d.get('MISTRAL_ALUT6',0),estALM=alm)
    return a,L,ram,ex
if __name__=='__main__':
    for f in sorted(glob.glob(sys.argv[1]+'/*.txt')):
        a,L,ram,ex=summ(f); print(os.path.basename(f)[:-4].ljust(22),L,'RAM=%d'%ram,ex)
