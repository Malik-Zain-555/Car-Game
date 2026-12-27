# Records the story in Urdu with Kokoro (Apache 2.0), a synthetic voice: no real person is copied.
# python3 tools/voices.py <out folder> <part> <parts>   needs kk.py (the voice engine wrapper), numpy, soundfile, ffmpeg
import sys,os,re,subprocess,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)));sys.path.insert(0,os.environ.get('KK','/tmp/w/tts'))
import urdu
CAST={ # voice mix, speed, pitch
'me':('hm_omega:.6,am_michael:.4',1.04,1.0),'mef':('hf_alpha:.6,af_bella:.4',1.04,1.0),
'chacha':('hm_psi:.6,bm_george:.4',.93,.9),'sana':('hf_beta:.55,af_heart:.45',1.05,1.0),'bilal':('hm_omega:.45,am_puck:.55',1.12,1.05),
'hamza':('hm_psi:.45,am_echo:.55',1.14,1.09),'ayesha':('hf_alpha:.55,af_kore:.45',1.1,.98),'usman':('hm_omega:.5,am_onyx:.5',1.0,.96),
'zara':('hf_beta:.5,af_nova:.5',1.15,1.05),'noor':('hf_alpha:.75,bf_emma:.25',1.0,.95),'kamran':('hm_psi:.5,am_fenrir:.5',1.0,.94),
'dara':('hm_omega:.5,bm_lewis:.5',.92,.87),'billa':('hm_omega:.45,am_adam:.55',1.0,.84),'tara':('hf_beta:.7,af_sarah:.3',1.1,.99),
'faizan':('hm_omega:.7,am_liam:.3',1.03,1.04),'munshi':('hm_psi:.65,bm_fable:.35',.98,1.02),'goon':('hm_psi:.6,am_onyx:.4',1.08,.9),
'khan':('hm_psi:.5,bm_daniel:.5',.95,.93),'racer':('hm_omega:.6,am_eric:.4',1.12,1.02),'clerk':('hm_psi:.7,am_puck:.3',1.18,1.12),
'rider':('hm_omega:.5,am_echo:.5',1.14,1.12),'gardener':('hm_psi:.8,bm_george:.2',.9,.88),'mechanic':('hm_omega:.7,am_santa:.3',1.02,.92),
'cop':('hm_psi:.6,am_adam:.4',1.12,.95),'man':('hm_omega',1.1,1.0),'woman':('hf_alpha',1.1,1.0),'keeper':('hm_psi',1.05,.97),
'seller':('hm_omega:.6,bm_fable:.4',1.04,.98),'tailor':('hf_beta',1.02,1.0),'rider1':('hm_psi:.8,am_michael:.2',1.05,1.03)}
def fem(t): # the same line said by a woman
    t=re.sub(r'(ooN) gaa\b',r'\1 gee',t);t=re.sub(r'taa (hooN|thaa)\b',lambda m:'tee '+m[1].replace('thaa','thee'),t)
    return t.replace('laut aayaa','laut aaee').replace('kaa thaa to','kee thee to')
def jobs():
    U=urdu.load();o=[]
    for l in open(os.environ.get('LINES','/tmp/w/lines2.txt'),encoding='utf8'):
        i,w,_=l.split(' ',2);i=int(i);o.append((str(i),w,U[i]))
        if w=='me':o.append((f'{i}f','mef',fem(U[i])))
    return o
if __name__=='__main__':
    out,k,n=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]);import kk,soundfile as sf
    for i,w,t in jobs()[k::n]:
        f=f'{out}/{i}.mp3'
        if os.path.exists(f):continue
        v,sp,pi=CAST[w];sp*=1.06 if '!' in t else 1
        a=kk.say(kk.ph(urdu.deva(t)),v,sp/pi);e=np.abs(a)>.012;j=np.flatnonzero(e)
        if len(j):a=a[max(0,j[0]-900):j[-1]+2600]
        sf.write(f'{out}/{i}.wav',a,24000)
        subprocess.run(['ffmpeg','-y','-v','error','-i',f'{out}/{i}.wav','-af',f'asetrate={int(24000*pi)},aresample=24000,highpass=f=80,acompressor=threshold=-20dB:ratio=3:attack=8:release=120:makeup=2,loudnorm=I=-17:TP=-1.5:LRA=7','-ar','24000','-ac','1','-b:a','40k','-map_metadata','-1','-write_xing','0','-id3v2_version','0',f],check=True);os.remove(f'{out}/{i}.wav')
