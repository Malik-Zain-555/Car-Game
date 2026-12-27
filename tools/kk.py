import numpy as np,onnxruntime as ort,espeakng_loader,re
from phonemizer.backend.espeak.wrapper import EspeakWrapper
from phonemizer.backend import EspeakBackend
EspeakWrapper.set_library(espeakng_loader.get_library_path());EspeakWrapper.set_data_path(espeakng_loader.get_data_path())
K='/tmp/w/tts/x/kokoro-multi-lang-v1_0/'
N='af_alloy af_aoede af_bella af_heart af_jessica af_kore af_nicole af_nova af_river af_sarah af_sky am_adam am_echo am_eric am_fenrir am_liam am_michael am_onyx am_puck am_santa bf_alice bf_emma bf_isabella bf_lily bm_daniel bm_fable bm_george bm_lewis ef_dora em_alex ff_siwis hf_alpha hf_beta hm_omega hm_psi if_sara im_nicola jf_alpha jf_gongitsune jf_nezumi jf_tebukuro jm_kumo pf_dora pm_alex pm_santa zf_xiaobei zf_xiaoni zf_xiaoxiao zf_xiaoyi zm_yunjian zm_yunxi zm_yunxia zm_yunyang em_santa'.split()
V=np.fromfile(K+'voices.bin',np.float32).reshape(-1,510,1,256)
TOK={}
for l in open(K+'tokens.txt',encoding='utf8').read().split('\n'):
    if l:
        a,b=l.rsplit(' ',1);TOK[a]=int(b)
TOK.setdefault(' ',16)
B={}
def ph(t,lang='hi'):
    b=B.get(lang) or B.setdefault(lang,EspeakBackend(lang,preserve_punctuation=True,with_stress=True,language_switch='remove-flags'))
    p=b.phonemize([t])[0].strip()
    for a,c in(('ʲ','j'),('r','ɹ'),('x','k'),('ɬ','l')):
        if a in'rx' :continue
        p=p.replace(a,c)
    return p
S=None
def voice(spec):
    # 'hm_omega:.7,am_onyx:.3'
    v=0;w=0
    for q in spec.split(','):
        n,_,k=q.partition(':');k=float(k or 1);v=v+V[N.index(n)]*k;w+=k
    return v/w
def say(p,spec,speed=1.):
    global S
    if S is None:
        o=ort.SessionOptions();o.intra_op_num_threads=1;S=ort.InferenceSession(K+'model.onnx',o)
    t=[TOK[c] for c in p if c in TOK];v=voice(spec)[min(len(t),509)]
    n=[i.name for i in S.get_inputs()]
    return S.run(None,{n[0]:np.array([[0,*t,0]],np.int64),n[1]:v.astype(np.float32).reshape(1,256),n[2]:np.array([speed],np.float32)})[0].reshape(-1)
