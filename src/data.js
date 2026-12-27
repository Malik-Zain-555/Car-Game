import {HMAPS} from './highway.js';
// Cars: real-world figures (approximate). kw = power, kg = kerb mass, top = km/h, d = driven wheels, g = grip, off = high and soft off the road. Sounds are in engines.js.
export const CARS=[
{id:'suzuki-carry',name:'Suzuki Carry (Bolan)',year:1988,kw:29,kg:760,top:120,gears:4,red:6000,d:'r',g:.86,price:0,col:'#e9e9e4',cls:'D'},
{id:'suzuki-swift',name:'Suzuki Swift',year:2022,kw:66,kg:900,top:180,gears:5,red:6300,d:'f',g:.98,price:0,col:'#7d1020',cls:'D'},
{id:'toyota-corolla',name:'Toyota Corolla KE80',year:1985,kw:55,kg:900,top:165,gears:5,red:6200,d:'f',g:.93,price:3500,col:'#aeb6c4',cls:'D'},
{id:'honda-city',name:'Honda City',year:2017,kw:88,kg:1090,top:195,gears:5,red:6600,d:'f',g:.98,price:6000,col:'#2c4145',cls:'D'},
{id:'toyota-prius',name:'Toyota Prius',year:2012,kw:100,kg:1380,top:180,gears:5,red:5400,d:'f',g:.96,price:7000,col:'#8fa09c',cls:'D'},
{id:'honda-civic',name:'Honda Civic EG6',year:1991,kw:125,kg:1050,top:212,gears:5,red:8000,d:'f',g:1.05,price:11000,col:'#c9bd2e',cls:'C'},
{id:'toyota-ae86',name:'Toyota AE86 Trueno',year:1985,kw:96,kg:940,top:200,gears:5,red:7600,d:'r',g:1.0,price:13000,col:'#f2f2f0',cls:'C'},
{id:'toyota-hilux',name:'Toyota Hilux Vigo',year:2007,kw:126,kg:1850,top:180,gears:5,red:4800,d:'a',g:.95,price:15000,col:'#b9bdbf',cls:'C',off:1},
{id:'vw-golf',name:'Volkswagen Golf GTI Mk8',year:2021,kw:180,kg:1460,top:250,gears:7,red:6500,d:'f',g:1.1,price:24000,col:'#e8e8e8',cls:'B'},
{id:'bmw-m3-e30',name:'BMW M3 E30',year:1988,kw:147,kg:1200,top:235,gears:5,red:7200,d:'r',g:1.08,price:28000,col:'#b1060f',cls:'B'},
{id:'toyota-land-cruiser',name:'Toyota Land Cruiser V8',year:2017,kw:227,kg:2580,top:210,gears:6,red:5600,d:'a',g:1.0,price:32000,col:'#f1f1ef',cls:'B',off:1},
{id:'mercedes-gclass',name:'Mercedes-Benz G-Class',year:2012,kw:285,kg:2500,top:210,gears:7,red:6000,d:'a',g:1.0,price:38000,col:'#0b0c0e',cls:'B',off:1},
{id:'mitsubishi-lancer-evolution',name:'Mitsubishi Lancer Evo VI',year:1999,kw:206,kg:1360,top:245,gears:5,red:7300,d:'a',g:1.16,price:42000,col:null,cls:'A'},
{id:'nissan-skyline-r34',name:'Nissan Skyline GT-R R34',year:1999,kw:246,kg:1560,top:265,gears:6,red:8000,d:'a',g:1.18,price:56000,col:'#0d2fae',cls:'A'},
{id:'toyota-supra-mk4',name:'Toyota Supra Mk4',year:1995,kw:300,kg:1510,top:285,gears:6,red:7200,d:'r',g:1.14,price:60000,col:'#c8322a',cls:'A'},
{id:'ford-mustang',name:'Ford Mustang Shelby GT500',year:2020,kw:567,kg:1890,top:290,gears:7,red:7300,d:'r',g:1.18,price:74000,col:'#0b2f80',cls:'A'},
{id:'dodge-challenger',name:'Dodge Challenger SRT',year:2018,kw:527,kg:2020,top:300,gears:6,red:6200,d:'r',g:1.12,price:78000,col:'#3a1572',cls:'A'},
{id:'bmw-m4-f82',name:'BMW M4 F82',year:2016,kw:331,kg:1570,top:280,gears:7,red:7500,d:'r',g:1.22,price:82000,col:'#4fa9dc',cls:'A'},
{id:'porsche-911-gt3',name:'Porsche 911 GT3 RS',year:2016,kw:368,kg:1420,top:310,gears:7,red:8800,d:'r',g:1.36,price:145000,col:'#e2510a',cls:'S'},
{id:'ferrari-f40',name:'Ferrari F40',year:1987,kw:352,kg:1250,top:324,gears:5,red:7750,d:'r',g:1.24,price:190000,col:'#a80a0a',cls:'S'},
{id:'lamborghini-revuelto',name:'Lamborghini Revuelto',year:2023,kw:747,kg:1772,top:350,gears:8,red:9500,d:'a',g:1.4,price:260000,col:'#e85d04',cls:'S'},
{id:'mclaren-p1',name:'McLaren P1',year:2013,kw:674,kg:1490,top:350,gears:7,red:8300,d:'r',g:1.42,price:320000,col:'#b98a3c',cls:'S'},
{id:'bugatti-chiron',name:'Bugatti Chiron',year:2021,kw:1103,kg:1995,top:420,gears:7,red:6900,d:'a',g:1.42,price:450000,col:'#7aa3c7',cls:'X'},
{id:'koenigsegg-jesko',name:'Koenigsegg Jesko',year:2020,kw:955,kg:1420,top:445,gears:9,red:8500,d:'r',g:1.5,price:600000,col:null,cls:'X'},
];
// Two wheels. bike = where the rider sits [height, along the bike] and how: ride upright, sport crouched, scoot feet together. Weights include a rider.
export const BIKES=[
{id:'honda-cd70',name:'Honda CD 70',year:1990,kw:4.6,kg:150,top:88,gears:4,red:8500,d:'r',g:.92,price:900,col:null,cls:'70 cc',bike:[.79,-.24,'ride']},
{id:'vespa',name:'Vespa 150',year:1962,kw:6.5,kg:175,top:95,gears:4,red:6500,d:'r',g:.9,price:1800,col:null,cls:'150 cc',bike:[.8,-.27,'scoot']},
{id:'honda-cg125',name:'Honda CG 125',year:1992,kw:8.4,kg:168,top:112,gears:5,red:9000,d:'r',g:.95,price:1600,col:null,cls:'125 cc',bike:[.86,-.2,'ride']},
{id:'bajaj-pulsar',name:'Bajaj Pulsar 135',year:2010,kw:10,kg:188,top:118,gears:5,red:9500,d:'r',g:1,price:2600,col:null,cls:'135 cc',bike:[.86,-.2,'ride']},
{id:'yamaha-fz16',name:'Yamaha FZ16',year:2009,kw:10.6,kg:200,top:122,gears:5,red:9000,d:'r',g:1.04,price:3200,col:null,cls:'153 cc',bike:[.79,-.26,'ride']},
{id:'honda-bros',name:'Honda Bros 150',year:2003,kw:10.4,kg:186,top:118,gears:5,red:8500,d:'r',g:.98,price:3600,col:'#b3121d',cls:'150 cc',off:1,bike:[.84,-.25,'ride']},
{id:'harley-el',name:'Harley-Davidson EL',year:1936,kw:32,kg:335,top:155,gears:4,red:5000,d:'r',g:.95,price:14000,col:null,cls:'1000 cc',bike:[.82,-.27,'ride']},
{id:'honda-cb750',name:'Honda CB 750 Four',year:1970,kw:50,kg:290,top:200,gears:5,red:8500,d:'r',g:1.02,price:12000,col:'#d8b21c',cls:'750 cc',bike:[.86,-.22,'ride']},
{id:'honda-cb500x',name:'Honda CB500X',year:2019,kw:36,kg:270,top:182,gears:6,red:8600,d:'r',g:1.12,price:16000,col:'#a80a0a',cls:'500 cc',off:1,bike:[.83,-.26,'ride']},
{id:'kawasaki-zx6r',name:'Kawasaki Ninja ZX-6R',year:2019,kw:95,kg:268,top:262,gears:6,red:15500,d:'r',g:1.3,price:34000,col:null,cls:'636 cc',bike:[.82,-.2,'sport']}];
// vehicles that are only found in traffic
export const EXTRA=[
{id:'rickshaw',name:'Auto rickshaw',kw:9,kg:430,top:75,gears:4,red:5600,d:'r',g:.8,col:'#1f7a3d',cls:'D'},
{id:'truck',name:'Painted truck',kw:150,kg:7200,top:115,gears:6,red:2800,d:'r',g:.78,col:'#c4202f',cls:'D'},
{id:'bus',name:'Double-decker bus',kw:170,kg:9000,top:105,gears:6,red:2600,d:'r',g:.76,col:'#b3121d',cls:'D'},
{id:'toyota-camry',name:'Toyota Camry',kw:150,kg:1550,top:215,gears:6,red:6400,d:'f',g:1,col:'#e9a800',cls:'C'},
{id:'kia-sportage',name:'Kia Sportage',kw:135,kg:1600,top:200,gears:6,red:6200,d:'f',g:.98,col:'#8b9095',cls:'C'}];
export const car=id=>CARS.find(c=>c.id===id)||BIKES.find(c=>c.id===id)||EXTRA.find(c=>c.id===id);
export const VEH=[...CARS,...BIKES];
export const PAINTS=['#f1f1ef','#0b0c0e','#8d949b','#a80a0a','#e2510a','#e0b400','#1b6b3a','#0d2fae','#4fa9dc','#3a1572','#7d1020','#b98a3c'];
// Maps: left = traffic keeps left; base = what lies between the buildings; tr = traffic mix; pal = wall tints; walls = texture layers to use
const PK=['#e8dcc6','#d9c3a0','#cfd3cf','#e6cfc0','#c9b79a','#dfe3df','#d8b48c','#b9c4b4'];
export const MAPS=[
{id:'chakwal',name:'Chakwal',country:'Pakistan',blurb:'Home. Pindi Road, Talagang Road and the bypass, street by street',left:1,base:'dirt',pk:1,palm:.1,haze:.35,fill:[100,-190,1250],pal:['#e6cfa6','#d6b384','#c58a5e','#eadfc8','#d8c7a4','#c9d2c4'],walls:[0,2,3,1,5]},
{id:'lahore',name:'Lahore',country:'Pakistan',blurb:'Walled City, Minar-e-Pakistan, Badshahi Mosque',left:1,base:'dirt',pk:1,palm:.25,sun:[.62,.9],haze:.55,pal:PK,walls:[0,1,2,3,4,5]},
{id:'karachi',name:'Karachi',country:'Pakistan',blurb:'Mazar-e-Quaid, Saddar and M.A. Jinnah Road',left:1,base:'dirt',pk:1,palm:.6,haze:.4,pal:PK,walls:[0,1,2,5,6]},
{id:'islamabad',name:'Islamabad',country:'Pakistan',blurb:'Faisal Mosque under the Margalla Hills',left:1,base:'grass',pk:1,palm:.08,haze:.22,fir:.25,pal:['#eee8dc','#dcd6c8','#cfd5d2','#e6dccb','#c8b8a0'],walls:[0,1,6,3],lush:1},
{id:'faisalabad',name:'Faisalabad',country:'Pakistan',blurb:'Clock Tower and its eight bazaars',left:1,base:'dirt',pk:1,palm:.2,haze:.5,pal:PK,walls:[0,1,2,3,4]},
{id:'hunza',name:'Hunza Valley',country:'Pakistan',blurb:'Karakoram Highway below 7,000 m peaks',left:1,base:'mountain',pk:1,palm:0,haze:.12,fir:.0,pal:['#d8cdbb','#c4b49a','#b8ab98','#e4ddd0'],walls:[0,7,5,2]},
{id:'dubai',name:'Dubai',country:'United Arab Emirates',blurb:'Burj Khalifa and Sheikh Zayed Road',left:0,base:'sand',palm:.95,haze:.3,pal:['#efe6d6','#dccfb8','#e9e9e6','#c9ccd0','#d8c4a4'],walls:[0,1,6],glass:.6},
{id:'london',name:'London',country:'United Kingdom',blurb:'Big Ben, the London Eye and the Thames',left:1,base:'paved',palm:0,haze:.3,pal:['#c9a37c','#b98563','#e6dfd0','#d8d2c4','#a9805f','#efe9dc'],walls:[4,3,0,6,1]},
{id:'paris',name:'Paris',country:'France',blurb:'Champs-Élysées, Eiffel Tower, Arc de Triomphe',left:0,base:'paved',palm:0,haze:.22,pal:['#efe3cb','#e8d9bd','#f0e8d6','#e2d3b6'],walls:[0,1,6]},
{id:'newyork',name:'New York',country:'United States',blurb:'Times Square, Fifth Avenue and the Empire State',left:0,base:'paved',palm:0,haze:.24,pal:['#b98a6c','#a8785c','#d6cbb8','#9c8f80','#c5c2ba','#8a5f4b'],walls:[3,4,6,5,1],glass:.35},
{id:'tokyo',name:'Tokyo',country:'Japan',blurb:'Tokyo Tower, Roppongi and the raised expressway',left:1,base:'paved',palm:0,haze:.2,pal:['#dcdcd8','#c8c4bb','#e6e2d8','#b4b6b6','#cfbfa8'],walls:[1,6,5,0],glass:.3},
// the same streets in another season, with their own light and weather
{id:'hunza-winter',of:'hunza',g:1,name:'Hunza in January',country:'Pakistan, winter',blurb:'Snow on the Karakoram Highway. Brake early.',season:'winter',time:'10',weather:'snow'},
{id:'lahore-basant',of:'lahore',g:1,name:'Basant in Lahore',country:'Pakistan, spring',blurb:'Kites over the Walled City, blossom on the trees',season:'spring',time:'16.8',weather:'clear',kites:1},
{id:'karachi-monsoon',of:'karachi',g:1,name:'Karachi monsoon',country:'Pakistan, monsoon',blurb:'Thunder, flooded corners and glowing streets',season:'monsoon',time:'18.1',weather:'storm'},
{id:'islamabad-autumn',of:'islamabad',g:1,name:'Margalla autumn',country:'Pakistan, autumn',blurb:'Golden avenues under the hills',season:'autumn',time:'16.4',weather:'clear'},
{id:'newyork-snow',of:'newyork',g:1,name:'New York blizzard',country:'United States, winter',blurb:'Yellow cabs, white avenues, lights coming on',season:'winter',time:'17.4',weather:'snow'},
{id:'tokyo-sakura',of:'tokyo',g:1,name:'Sakura in Tokyo',country:'Japan, spring',blurb:'Petals on the wind below Tokyo Tower',season:'spring',time:'9',weather:'clear'},
{id:'paris-autumn',of:'paris',g:1,name:'Paris in October',country:'France, autumn',blurb:'Leaves on the boulevards, low sun, long shadows',season:'autumn',time:'17',weather:'clear'},
{id:'london-fog',of:'london',g:1,name:'London fog',country:'United Kingdom, autumn',blurb:'Street lamps in the mist, sirens somewhere ahead',season:'autumn',time:'19.2',weather:'fog'},
// made for driving, not for living in
{id:'cholistan',gen:'desert',g:2,name:'Cholistan rally',country:'Pakistan, desert',blurb:'Dunes, dirt tracks and Derawar Fort',left:1,base:'sand',pk:1,wild:1,tint:'desert',palm:.12,haze:.5,pal:PK,walls:[0,5,2],time:'17',weather:'clear'},
{id:'circuit',gen:'circuit',g:2,name:'Ravi Raceway',country:'Race track',blurb:'4 km of kerbs, grandstands and one long straight',left:0,base:'grass',track:1,tint:'night',palm:0,haze:.15,pal:['#dfe3e6','#c9ccd0'],walls:[0,1],time:'16.6',weather:'clear'},
{id:'stunts',gen:'stunts',g:2,name:'Stunt yard',country:'Playground',blurb:'Ramps, gaps, a bowl and nothing to be careful with',left:0,base:'paved',track:1,tint:'night',palm:.4,haze:.15,pal:['#dfe3e6','#d8b48c'],walls:[0,1],time:'17.4',weather:'clear'},
];
MAPS.push(...HMAPS);
