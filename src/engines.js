// One voice per vehicle. L = recordings [file, rpm it was recorded at, level], cross-faded by revs.
// A recording of an engine with another number of cylinders is listed at the rpm where both fire equally often.
// eq = body and exhaust tone, bov = blow-off valve, wh = turbo whistle, sc = supercharger whine, pop = exhaust crackle on the overrun, ev = electric motor
const lo=(g,f=110)=>['lowshelf',f,.7,g],hi=(g,f=2600)=>['highshelf',f,.7,g],pk=(f,g,q=1.1)=>['peaking',f,q,g];
export const VOICE={
'suzuki-carry':{L:[['i3b_idle',824,.9],['g_i3_mid',3200,.85],['g_i4_high',5720,.55]],eq:[lo(-7,140),pk(640,5),hi(-3)]},
'suzuki-swift':{L:[['swift_idle',958,.9],['swift_rev',1419,.9],['i4b_rev',2529,.85],['g_i4_high',4290,.7]],eq:[pk(320,3),hi(2)]},
'toyota-corolla':{L:[['../fx/eng_sedan_idle',837,.85],['../fx/eng_sedan_low',1473,.9],['../fx/eng_sedan_mid',2010,.9],['g_i4_mid',3900,.75]],eq:[lo(-3),pk(950,4),hi(-4)]},
'honda-city':{L:[['accord',905,.9],['i4_rev',2274,.9],['g_i4_mid',3900,.55],['i4hi_hi',7317,.4]],eq:[pk(1500,2),hi(-2)]},
'toyota-prius':{L:[['i4s_idle',877,.5],['i4b_rev',2529,.6],['g_i4_mid',3900,.45]],eq:[lo(3),hi(-9,1500)],ev:.5},
'honda-civic':{L:[['i4_idle',1489,.85],['g_i4_low',2190,.75],['g_i4_mid',3900,.85],['i4hi_hi',7317,1]],eq:[pk(1900,5),hi(3)],pop:.3},
'toyota-ae86':{L:[['g_i4_idle',1540,.9],['g_i4_low',2190,.95],['i4b_rev',2529,.6],['g_i4_high',4290,.95],['i4hi_hi',7317,.65]],eq:[lo(-2),pk(1200,6,1.6),hi(1)],pop:.35},
'toyota-hilux':{L:[['hilux_idle',729,1],['hilux_a',972,1],['hilux_b',1207,1],['hilux_c',1431,.95],['hilux_d',2093,.95]],eq:[lo(3),pk(2300,3)],wh:.5},
'vw-golf':{L:[['i4t_idle',1463,.9],['i4_rev',2274,.95],['g_i4turbo_mid',4500,.55]],eq:[lo(3,160),pk(480,3),hi(-2)],bov:.6,wh:.6,pop:.7},
'bmw-m3-e30':{L:[['i4_idle',1489,.85],['i4_rev',2274,.75],['g_i4_mid',3900,.9],['../i6_high',8145,.7]],eq:[pk(780,5,1.4),pk(2600,3)],pop:.4},
'toyota-land-cruiser':{L:[['v8x54_idle',999,.85],['g_v8_low',1690,.65],['v8x50_mid',3747,.9]],eq:[lo(3),hi(-6,1800)]},
'mercedes-gclass':{L:[['v8x62_idle',635,1],['v8x57_rev',1444,1],['g_v8_mid',2880,1],['g_v8_high',5520,.7]],eq:[lo(5,130),pk(210,3),hi(-3)],pop:.6},
'mitsubishi-lancer-evolution':{L:[['f4t_idle',722,.8],['i4t_idle',1463,.8],['g_i4turbo_mid',4500,1]],eq:[pk(560,4),pk(2100,4)],bov:1,wh:1,pop:.8},
'nissan-skyline-r34':{L:[['i6_idle',757,.95],['i6old_rev',2285,.9],['i6t_rev',3530,.75],['../i6_high',5430,.6]],eq:[pk(400,4),pk(1500,5,1.6)],bov:.9,wh:.9,pop:.5},
'toyota-supra-mk4':{L:[['i6big_idle',1419,.8],['i6t_rev',3530,1.05]],eq:[lo(3),pk(900,3)],bov:1.1,wh:1.2,pop:.6},
'ford-mustang':{L:[['v8xcam_idle',1036,1],['g_v8_low',1690,1],['g_v8_mid',2880,.7],['v8xsc_hi',6478,.8]],eq:[lo(4),pk(1300,2)],sc:.8,pop:.7},
'dodge-challenger':{L:[['v8x57_idle',805,1.05],['v8xbb_rev',2265,1],['../fx/eng_muscle_high',4494,.9],['v8xsc_hi',6478,.5]],eq:[lo(7,140),pk(170,4),hi(-2)],sc:1.1,pop:.8},
'bmw-m4-f82':{L:[['../i6_idle',698,.9],['../i6_low',2260,1],['../i6_mid',3262,.95],['../i6_high',5430,.75]],eq:[pk(620,3)],bov:.35,wh:.5,pop:.9},
'porsche-911-gt3':{L:[['f4old_idle',612,.7],['f6_mid',3706,1],['f6_hi',5193,1.05]],eq:[pk(1100,3),hi(4)],pop:.4},
'ferrari-f40':{L:[['v8f_idle',1087,.9],['v8f_rev',1657,.9],['v8f_hi',4342,1],['../v8_high',6960,.65]],eq:[pk(1400,3),hi(2)],bov:1.2,wh:1.1,pop:1},
'lamborghini-revuelto':{L:[['g_v12_idle',1090,.9],['g_v12_mid',2800,1],['g_v12_high',4000,1.05]],eq:[pk(900,3),hi(3)],ev:.18,pop:.7},
'mclaren-p1':{L:[['g_v8_idle',750,.75],['../v8_mid',2747,.9],['v8x50_mid',3747,.7],['v8xsc_hi',6478,.8]],eq:[pk(480,5,1.4),hi(-1)],bov:.8,wh:1.4,ev:.25,pop:.8},
'bugatti-chiron':{L:[['v10b_idle',770,1],['g_v10_mid',2000,1],['g_v10_high',4500,.9]],eq:[lo(7,150),pk(260,4),hi(-3)],bov:1.3,wh:1.5,pop:.5},
'koenigsegg-jesko':{L:[['v8f_idle',1087,.7],['v10a_idle',2002,.8],['v8f_hi',4342,.7],['v8xsc_hi',6478,1]],eq:[lo(3),pk(2000,4),hi(4)],bov:1,wh:1.3,pop:1.2},
// two wheels
'honda-cd70':{L:[['honda70',2885,1]],eq:[lo(-8,160),pk(700,5),pk(2100,4)],one:1},
'honda-cg125':{L:[['b_scooter-honda',3000,1]],eq:[lo(-1),pk(420,4),hi(1)],one:1},
'yamaha-fz16':{L:[['b_engine-idle',3000,.9],['b_engine-pull-low',4400,.75]],eq:[lo(-3),pk(900,3)],one:1},
'bajaj-pulsar':{L:[['b_engine-low',3000,.9],['b_engine-mid',4600,.8],['b_engine-high',6600,.75]],eq:[pk(560,4)],one:1},
'harley-el':{L:[['i1_idle',1692,1.1],['b_engine-pull-high',3400,.8]],eq:[lo(8,130),pk(180,4),hi(-4)],one:1,pop:.5},
'vespa':{L:[['b_scooter-vespa',3000,1]],eq:[lo(-5),pk(1300,4)],one:1},
'kawasaki-zx6r':{L:[['v4_idle',1973,.8],['../fx/eng_moto_low',3200,.9],['i4hi_hi',7317,1]],eq:[pk(1700,4),hi(4)],pop:.7},
'honda-cb500x':{L:[['g_moto_idle',1340,1],['g_moto_mid',3790,1],['g_moto_high',4570,.9]],eq:[lo(3)],pop:.5},
'honda-bros':{L:[['b_engine-idle',3000,.9],['b_engine-pull-high',3900,.9]],eq:[lo(3),pk(330,4)],one:1,pop:.3},
'honda-cb750':{L:[['g_i4_idle',1540,.9],['../fx/eng_moto_low',3200,.9],['g_i4_high',5720,.8]],eq:[lo(3),pk(300,3)],pop:.4},
// traffic
'rickshaw':{L:[['b_scooter-kinetic',3000,1]],eq:[lo(-4),pk(500,5)],one:1},
'truck':{L:[['d6big_idle',700,1],['g_diesel_mid',1500,.9],['d6big_rev',1752,1]],eq:[lo(4)]},
'bus':{L:[['g_bus_idle',600,1],['g_bus_low',1660,.9],['g_bus_mid',2240,.9]],eq:[lo(2)]},
'toyota-camry':{L:[['i4_idle',1489,.8],['i4b_rev',2529,.8]],eq:[hi(-5)]},
'kia-sportage':{L:[['i4s_idle',877,.8],['i4_rev',2274,.8]],eq:[lo(2),hi(-4)]},
'police':{L:[['v8x57_idle',805,.9],['g_v8_mid',2880,.9],['g_v8_high',5520,.75]],eq:[lo(3)]}};
VOICE.esteem={L:[['esteem',935,.9],['i4_rev',2274,.8]],eq:[pk(500,3)]};
