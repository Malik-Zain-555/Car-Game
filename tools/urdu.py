# Turns the story's Urdu, written the way it sounds in tools/urdu.txt, into Devanagari for the voice engine
# and into everyday Roman Urdu for the subtitles. python3 tools/urdu.py prints both.
import re,os
HERE=os.path.dirname(os.path.abspath(__file__))
C={'chh':'छ','ch':'च','kh':'ख','gh':'घ','jh':'झ','Th':'ठ','Dh':'ढ','Rh':'ढ़','th':'थ','dh':'ध','ph':'फ','bh':'भ','sh':'श','k':'क','g':'ग','j':'ज','T':'ट','D':'ड','R':'ड़','t':'त','d':'द','n':'न','p':'प','b':'ब','m':'म','y':'य','r':'र','l':'ल','v':'व','w':'व','s':'स','h':'ह','z':'ज़','f':'फ़','q':'क़','K':'ख़','G':'ग़'}
V={'aa':('आ','ा'),'ai':('ऐ','ै'),'au':('औ','ौ'),'ee':('ई','ी'),'oo':('ऊ','ू'),'a':('अ',''),'i':('इ','ि'),'u':('उ','ु'),'e':('ए','े'),'o':('ओ','ो')}
W={'voh':'वो','vohee':'वही','vaheeN':'वहीं','vo':'वो','yahee':'यही','yaheeN':'यहीं','naheeN':'नहीं','shehr':'शहर','kyuN':'क्यों','kyuNke':'क्योंकि','ke':'के','munh':'मुँह','behen':'बहन','pooch':'पूछ','insheeT':'','unhoN':'उन्हों','unhone':'उन्होंने','unhen':'उन्हें','unheN':'उन्हें','inheN':'इन्हें','inhoN':'इन्हों','tumheN':'तुम्हें','kaun':'कौन','bahut':'बहुत','chaae':'चाय','please':'प्लीज़','god':'गोद','allaah':'अल्लाह','sar':'सर','e':'ए','laaiv':'लाइव','lehNgaa':'लहंगा','phainko':'फेंको','masalaa':'मसला','ujlat':'','pohanchaao':'पहुँचाओ','pohanchnaa':'पहुँचना','pohanchne':'पहुँचने','jumeraat':'जुमेरात','jumeraat ko':'जुमेरात को'}
def low(w):return w[0].lower()+w[1:] if w[0] in 'ABCEFHIJLMNOPQSUVWXYZ' else w
# at the start of a sentence T D K G R may be only a capital letter: these words really start with the special sound
HARD=set('DaTe TooTaa Daraa Dabbe Dabbaa Dabbaa. Drift Draaivar DhoonDho DhoonDhne DhoonDh Tip Trekar Theek ThanDee ThanDaa Thikaane Thikaanaa Topee ToTaa TrasT Trak TrakoN Taaimar Taiksee Traifik TrenD Dram Dhang Dartaa Dar Daraao Daraate Daalaa Dileevaree Kat Kaalee Karaash Karaab Katm Kabar Kud Kauf Kayaal Kaatir Koon Kaan Kudaa Koobsoorat Kaane Gaayab Galat Galtee TooTaa TaNkee Deskk Desk Kaanaa'.split())
def words(t):
    first=True
    for m in re.finditer(r"[A-Za-z]+|[^A-Za-z]+",t):
        w=m.group()
        if not w[0].isalpha():
            if re.search(r'[.!?:]',w):first=True
            yield None,w;continue
        if first and w[0] in 'TDKGR' and w not in HARD and w!='Khaan':w=w[0].lower()+w[1:]
        elif w[0] in 'KDTGR' and w in('Daaraa',):w='d'+w[1:]
        first=False;yield low(w),None
def dev(w):
    if w in W and W[w]:return W[w]
    w=re.sub(r'eh(?=[bcdfgjklmnpqrstvzTDRKG]|$)','ah',w);prev=''
    o='';i=0;pc=False
    while i<len(w):
        if w[i]=='N':
            o+='ँ' if o and o[-1] in 'अआउऊाुू' or pc else 'ं';i+=1;pc=False;continue
        for n in(3,2,1):
            k=w[i:i+n]
            if k in C:
                o+=('्' if pc and prev!='h' else '')+C[k];pc=True;prev=k;i+=n;break
            if k in V and len(k)==n:
                o+=V[k][1] if pc else V[k][0];pc=False;i+=n;break
        else:i+=1
    return o
EN={'DaTe':'datay','too':'tu','vo':'woh','teen':'teen','gaaRee':'gaari','polees':'police','pulees':'police','inspekTar':'inspector','raaiDar':'rider','raaiDaroN':'riders','baaik':'bike','baaikeN':'bikes','fon':'phone','posTar':'poster','kaimraa':'camera','kaimre':'camere','flaish':'flash','flaiT':'flat','Trak':'truck','TrakoN':'trucks','helmeT':'helmet','baink':'bank','garaaj':'garage','varkshaap':'workshop','tharmas':'thermos','maarkeT':'market','seeT':'seat','bam':'bomb','kichan':'kitchen','Taaimar':'timer','aarDar':'order','OTograaf':'autograph','oTograaf':'autograph','paarsal':'parcel','sekanD':'second','minaT':'minute','plaan':'plan','lisT':'list','klinik':'clinic','klinikoN':'clinics','embulens':'ambulance','haarn':'horn','injan':'engine','jeep':'jeep','jeepeN':'jeeps','roD':'road','meN':'mein','maiN':'main','haiN':'hain','ham':'hum','naheeN':'nahin','voh':'woh','bhaaee':'bhai','chaae':'chai','Trekar':'tracker','Dileevaree':'delivery','faalovar':'followers','kamenTs':'comments','reseN':'races','res':'race','daakTar':'doctor','DaakTar':'doctor','taiksee':'taxi','Taiksee':'taxi','Draaivar':'driver','gaarD':'guard','baathroom':'bathroom','rikaarD':'record','laaiv':'live','chainal':'channel','kazan':'cousin','yaarD':'yard','jaj':'judge','shaarT':'short','kaT':'cut','Dram':'drum','krikeTar':'cricketer','TrenD':'trend','faail':'file','film':'film','heero':'hero','biznas':'business','naishnal':'National','TrasT':'Trust','sTor':'store','janral':'general','siTee':'City','Desk':'Desk','ilekTraaniks':'electronics','paark':'park','noTs':'notes','noT':'note','noToN':'noton','vain':'van','vaarD':'ward','saairan':'siren','saailensar':'silencer','aapreshan':'operation','theTar':'theatre','Traifik':'traffic','giyar':'gear','baaks':'box','finish':'finish','sTeering':'steering','sevenTee':'seventy','cheeTing':'cheating','please':'please','saains':'science','baiTree':'battery','fel':'fail','aarkiTekT':'architect','baiTing':'batting','maich':'match','kek':'cake','pleT':'plate','pleTeN':'plates','kharaash':'scratch','Karaash':'kharash','beeme':'beemay','futpaath':'footpath','fuTpaath':'footpath','bas':'bas','Drift':'drift','baig':'bag','lafz':'lafz','check':'check','tee':'tee','aaj':'aaj','allaah':'Allah','naa':'na','laakh':'lakh','abboo':'Abbu','ammee':'Ammi','seTh':'Seth','kaan':'Khan','bandar':'bandar','eedee':'eidi','haa':'ha','sar':'sir','baas':'boss','Kaan':'Khan','faizaan':'Faizan','kaamraan':'Kamran','daaraa':'Dara','usmaan':'Usman','taaraa':'Tara','noor':'Noor','laahaur':'Lahore','chaachaa':'Chacha','jugnoo':'Jugnu','sheraa':'Shera','billaa':'Billa','hamzaa':'Hamza','chakkar':'Chakkar','saahab':'Sahib','beebee':'Bibi','chauk':'chowk','Tee':'tee','vee':'vee','em':'em','aflaatoon':'aflatoon','smee':'smi'}
def show1(w):
    if w in EN:return EN[w]
    s=re.sub('N$','n',w).replace('N','n').replace('K','kh').replace('G','gh').replace('q','q').lower().replace('v','w')
    n=len(re.findall('aa|ee|oo|ai|au|[aeiou]',s))
    s=re.sub('aaee$','ai',s);s=re.sub('aae$','ae',s)
    if n>1:
        s=re.sub('aa$','a',s);s=re.sub('ee$','i',s);s=s[:2]+s[2:].replace('aa','a') if s.startswith('aa') else s.replace('aa','a')
    else:
        s=re.sub('^(.*[^a])aa$',r'\1a',s);s=re.sub('ee$','i',s)
    s=re.sub('een$','in',s) if n>1 else s
    return s
def show(t):
    o='';cap=True
    for w,p in words(t):
        if w is None:
            o+=p
            if re.search(r'[.!?:]',p):cap=True
            continue
        s=show1(w)
        if cap:s=s[0].upper()+s[1:]
        cap=False;o+=s
    return o
def deva(t):return ''.join(p if w is None else dev(w) for w,p in words(t)).replace('...',',').strip()
def load():return [l.split(' ',1)[1] for l in open(HERE+'/urdu.txt',encoding='utf8').read().strip().split('\n')]
if __name__=='__main__':
    for i,l in enumerate(load()):print(i,show(l),'|',deva(l))
