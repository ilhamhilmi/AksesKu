// The same scene descriptions feed the Figma importer and the standalone SVGs.
// Run `node design.js` in this directory to export the SVGs again.
const W = 390, H = 844;
const sand = '#FAF8F4', white = '#FFFFFF', ink = '#1C1917', muted = '#57534E', line = '#E5DFD3', blue = '#0B439F', deep = '#093786', navy = '#062453', pale = '#DCE8FC', route = '#2563EB', green = '#166534';
const pages = [], links = [];
const esc = s => String(s).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/"/g,'&quot;');
function page(key, name) { const p={key,name,children:[]}; pages.push(p); return p; }
function node(p,type,name,x,y,w,h,data={}) { const n=Object.assign({type,name,x,y,w,h},data);p.children.push(n);return n; }
function group(p,name,x,y,w,h,r=0) { return node(p,'group',name,x,y,w,h,{children:[],r}); }
function box(p,name,x,y,w,h,color,r=0,stroke=null,sw=1,opacity=1) { return node(p,'box',name,x,y,w,h,{color,r,stroke,sw,opacity}); }
function txt(p,value,x,y,w,size=14,weight=400,color=ink,align='left',lh=Math.round(size*1.45)) {
  return node(p,'text',value.split('\n')[0],x,y,w,lh*value.split('\n').length,{value,size,weight,color,align,lh});
}
function art(p,name,x,y,w,h,svg,vw=w,vh=h) {return node(p,'art',name,x,y,w,h,{svg,vw,vh});}
function action(p,name,x,y,w,h,to) {links.push({from:p.key,name,x,y,w,h,to});}
const paths={
  home:'M12 5.69 17 10.2V18h-2v-6H9v6H7v-7.8zM12 3 2 12h3v8h6v-6h2v6h6v-8h3z',
  search:'M15.5 14h-.79l-.28-.27a6.5 6.5 0 1 0-.7.7l.27.28v.79l5 5 1.49-1.49zm-5.99 0a4.5 4.5 0 1 1 0-9 4.5 4.5 0 0 1 0 9',
  map:'M20.5 3 15 5.1 9 3 3 5v16l6-2.1 6 2.1 6-2V3zm-10.5 2.5 4 1.4v11.6l-4-1.4zM5 6.5l3-1.1v11.8l-3 1.1zm14 11-3 1.1V6.8l3-1.1z',
  maps:'M20.5 3 15 5.1 9 3 3 5v16l6-2.1 6 2.1 6-2V3zm-10.5 2.5 4 1.4v11.6l-4-1.4z',
  profile:'M12 5.9a2.1 2.1 0 1 1 0 4.2 2.1 2.1 0 0 1 0-4.2m0 9c3 0 6.1 1.5 6.1 2.1v1.1H5.9V17c0-.6 3.1-2.1 6.1-2.1M12 4a4 4 0 1 0 0 8 4 4 0 0 0 0-8m0 9c-2.7 0-8 1.3-8 4v3h16v-3c0-2.7-5.3-4-8-4',
  plus:'M11 5h2v6h6v2h-6v6h-2v-6H5v-2h6z',back:'m20 12-1 1H7.83l5 5L11.4 19.4 4 12l7.4-7.4L12.83 6l-5 5H19z',
  close:'m18.3 5.71-1.41-1.42L12 9.17 7.11 4.29 5.7 5.71 10.59 10.6 5.7 15.49l1.41 1.41L12 12.01l4.89 4.89 1.41-1.41-4.89-4.89z',
  park:'m2 18 5-7 4 5 1.5-1.2-2.3-3L14 7l8 11z',
  locate:'M11 2h2v2.06a8 8 0 0 1 6.94 6.94H22v2h-2.06A8 8 0 0 1 13 19.94V22h-2v-2.06A8 8 0 0 1 4.06 13H2v-2h2.06A8 8 0 0 1 11 4.06zM12 6a6 6 0 1 0 0 12 6 6 0 0 0 0-12m0 3a3 3 0 1 1 0 6 3 3 0 0 1 0-6',
  pin:'M12 2a7 7 0 0 0-7 7c0 5.2 7 13 7 13s7-7.8 7-13a7 7 0 0 0-7-7m0 4a3 3 0 1 1 0 6 3 3 0 0 1 0-6',
  compass:'M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20m5.5 4.5-3.4 7.6-7.6 3.4 3.4-7.6zM12 10.8a1.2 1.2 0 1 0 0 2.4 1.2 1.2 0 0 0 0-2.4',
  nav:'m12 2 8 19-8-3.7L4 21z',chevron:'m9 6 6 6-6 6-1.5-1.5L12 12 7.5 7.5z',
  gallery:'M3 6H1v15a2 2 0 0 0 2 2h15v-2H3zm17-5H7a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h13a2 2 0 0 0 2-2V3a2 2 0 0 0-2-2m0 16H7V3h13zM8 15l3-4 2 2 3-4 3 6z',
  camera:'M20 5h-3l-2-2H9L7 5H4a2 2 0 0 0-2 2v12a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V7a2 2 0 0 0-2-2m0 14H4V7h4l2-2h4l2 2h4zM12 8a5 5 0 1 0 0 10 5 5 0 0 0 0-10m0 2a3 3 0 1 1 0 6 3 3 0 0 1 0-6',
  flip:'M3 8a9.5 9.5 0 0 1 16-3l2-2v7h-7l3-3a7 7 0 0 0-12 2zm18 8a9.5 9.5 0 0 1-16 3l-2 2v-7h7l-3 3a7 7 0 0 0 12-2z',
  clock:'M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20m0 2a8 8 0 1 1 0 16 8 8 0 0 1 0-16m-1 3h2v5l4 2.5-1 1.7-5-3.2z',
  directions:'M6 2a4 4 0 1 0 0 8 4 4 0 0 0 0-8m0 2a2 2 0 1 1 0 4 2 2 0 0 1 0-4m12 10a4 4 0 1 0 0 8 4 4 0 0 0 0-8m0 2a2 2 0 1 1 0 4 2 2 0 0 1 0-4M6 11h2v4h4v2H6z',
  mute:'M4 9h4l5-5v16l-5-5H4zM16 9l1.3-1.3 2.2 2.2 2.2-2.2L23 9l-2.2 2.2 2.2 2.2-1.3 1.3-2.2-2.2-2.2 2.2-1.3-1.3 2.2-2.2z',
  more:'M12 4a2 2 0 1 0 .01 0zm0 6a2 2 0 1 0 .01 0zm0 6a2 2 0 1 0 .01 0z',
  like:'M1 9h4v12H1zm6 0 7-8 1.6 1.6-.9 5.4H21a2 2 0 0 1 2 2v2l-4 9H9a2 2 0 0 1-2-2zm2 0v10h8.8l3.2-7v-2h-8.8l1-5.1z'
};
function icon(p,key,x,y,s,color=ink) {return art(p,key,x,y,s,s,`<path fill="${color}" fill-rule="evenodd" d="${paths[key]}"/>`,24,24);}
function circle(p,name,x,y,s,color,stroke=null,sw=1){return box(p,name,x,y,s,s,color,s/2,stroke,sw);}
function button(p,label,x,y,w,h,fill=blue,fg=white){box(p,label,x,y,w,h,fill,12,fill===white?line:null);txt(p,label,x,y+(h-24)/2,w,16,500,fg,'center',24);}
function bar(p,title,sub){box(p,'AppBar',0,0,390,56,sand);icon(p,'back',16,16,24);txt(p,title,72,sub?3:14,302,20,600);if(sub)txt(p,sub,72,31,302,14,400,muted);action(p,'Kembali',0,0,56,56,'BACK');}
function dock(p,active,interactive=true){
  const d=group(p,'DockShell / '+active,20,734,350,92);
  box(d,'Bayangan',2,17,346,75,'#23364D',32,null,1,.12);box(d,'Kaca biru tua',0,14,350,78,navy,32,null,1,.90);
  for(const [i,name,k] of [[0,'Home','home'],[1,'Search','search'],[3,'Maps','map'],[4,'Profile','profile']]){
    const cx=9+(i+.5)*66.4,sel=name===active;
    if(sel)box(d,'Tab aktif',cx-28.2,23,56.4,60,sand,23);
    const size=sel?26:23;icon(d,sel&&k==='map'?'maps':k,cx-size/2,53-size/2,size,sel?navy:'#B4BED0');
    if(interactive&&!sel)action(p,name,20+cx-30,756,60,60,({Home:'home',Search:'search',Maps:'map',Profile:'profile'})[name]);
  }
  const s=active==='Create'?69:64;
  circle(d,'Tombol buat',175-s/2,0,s,navy,sand,2);circle(d,'Latar tombol',175-(s-10)/2,5,s-10,active==='Create'?sand:'#082C6B');icon(d,'plus',160,(s-30)/2,30,active==='Create'?navy:sand);
  if(interactive&&active!=='Create')action(p,'Buat postingan',161,734,68,68,'camera');
}
// Original schematic map; blocks, streets, park paths and water are drawn locally.
function mapArtwork(){
 let shapes='<rect width="390" height="844" fill="#EEEAE1"/>';
 let seed=431;const random=()=>((seed=seed*16807%2147483647)/2147483647);
 shapes+='<g transform="rotate(-12 195 422)">';
 for(let y=-100;y<990;y+=64)for(let x=-130;x<520;x+=70){
   shapes+=`<rect x="${x+3}" y="${y+3}" width="61" height="55" rx="6" fill="${random()<.17?'#DCE6CF':'#E8E1D7'}"/>`;
   for(let b=0;b<5;b++){const bx=x+7+(b%3)*18,by=y+9+Math.floor(b/3)*22;shapes+=`<rect x="${bx}" y="${by}" rx="1.5" width="${(9+random()*8).toFixed(1)}" height="${(8+random()*10).toFixed(1)}" fill="#D5CEC1"/>`;}
 }
 for(let y=-100;y<990;y+=64)shapes+=`<path d="M-180 ${y}h780" stroke="#FDFBF7" stroke-width="6"/>`;
 for(let x=-130;x<520;x+=70)shapes+=`<path d="M${x} -150v1160" stroke="#FDFBF7" stroke-width="6"/>`;
 shapes+='</g><path d="M406 25C300 115 442 186 357 289S273 409 358 492 311 659 250 741 247 858 294 902" fill="none" stroke="#C4DADC" stroke-width="25"/><path d="M406 25C300 115 442 186 357 289S273 409 358 492 311 659 250 741 247 858 294 902" fill="none" stroke="#A8D2D9" stroke-width="17"/>';
 const roads=[['M-30 158Q90 178 138 250T281 324L430 291',14,'#F6D991'],['M-40 570L122 503 154 462 190 362Q201 331 281 324L360 188 414 144',15,'#F4D79A'],['M-20 695Q98 666 176 578T413 498',12,'#FFFDF6'],['M-18 41L106 111 182 152 280 150 415 206',10,'#FFFDF6'],['M11 875L82 747 122 620 122 503 62 404 -24 355',10,'#FFFDF6'],['M77 -20L106 111 84 210 60 287 62 404 154 462 280 478 405 440',9,'#FFFDF6'],['M223 890L164 743 176 578 280 478 281 324',8,'#FFFDF6']];
 roads.forEach(([d,w,c])=>{shapes+=`<path d="${d}" fill="none" stroke="#CEC6B6" stroke-width="${w+2}" stroke-linejoin="round"/><path d="${d}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linejoin="round"/>`;});
 shapes+='<path d="M184 201Q213 191 247 205L282 220Q303 230 293 254L272 295Q264 310 246 305L189 286Q173 281 167 261L158 232Q152 212 184 201Z" fill="#C1DAB6" stroke="#ACC79E" stroke-width="2"/><path d="M169 227Q203 209 236 220T283 244L266 281Q260 294 241 289L201 277Q179 269 175 252Z" fill="none" stroke="#F4EEDD" stroke-width="4"/><path d="M170 232L260 286M211 213L225 279" stroke="#EEE8D3" stroke-width="3"/>';
 for(const [x,y] of [[186,222],[197,217],[204,233],[247,230],[262,239],[256,272],[239,280],[185,252],[216,265]])shapes+=`<circle cx="${x}" cy="${y}" r="5" fill="#A1C494"/>`;
 return shapes;
}
const basemap=mapArtwork();
function map(p,x,y,w,h,oy=0){const g=group(p,'Peta ilustratif · Menteng',x,y,w,h);art(g,'Bangunan, jalan, sungai dan ruang hijau',0,oy,390,844,basemap,390,844);
 for(const [v,tx,ty,sz,c] of [['MENTENG',93,73,13,'#8C8575'],['Jl. Diponegoro',12,151,10,'#706553'],['Taman Suropati',184,259,11,'#43684F'],['Jl. Imam Bonjol',7,350,10,'#756E63'],['Jl. Surabaya',290,387,10,'#746F63'],['Jl. Teuku Umar',37,484,10,'#746F63'],['Cikini',294,548,12,'#888171'],['Jl. Sumenep',75,667,10,'#756B60']])txt(g,v,tx,ty+oy,132,sz,600,c);
 return g;}
function parkPin(p,x,y){circle(p,'Tempat wisata',x-24,y-24,48,green,white,3);icon(p,'park',x-11,y-11,22,white);}
function userDot(p,x,y,heading=false){box(p,'Halo lokasi',x-20,y-20,40,40,route,20,null,1,.16);circle(p,'Posisi pengguna',x-11,y-11,22,route,white,3);if(heading)icon(p,'nav',x-6,y-6,12,white);}
function mapBase(p,interactive=true){map(p,0,0,W,H);box(p,'Legenda peta',12,8,123,26,white,13);txt(p,'Peta ilustrasi',20,12,107,11,500,muted);circle(p,'Lokasi saya',338,10,40,'#FEEDC7');icon(p,'locate',347,19,22,'#78350F');parkPin(p,224,239);userDot(p,121,503);dock(p,'Maps',interactive);}
const mpage=page('map','07 • Peta Tempat');mapBase(mpage);action(mpage,'Postingan Taman Suropati',198,213,52,52,'popup');
const popup=page('popup','08 • Peta / Pin Taman Suropati');mapBase(popup,false);
box(popup,'Scrim dialog',0,0,W,H,ink,0,null,1,.45);
const card=group(popup,'PostCard / Wisata',20,90,350,618,16);
box(card,'Kartu',0,0,350,618,white,16,line);
circle(card,'Avatar',17,17,40,pale);txt(card,'DP',17,27,40,14,600,'#082C6B','center');txt(card,'Dinda Prameswari',69,26,230,14,600);icon(card,'more',309,25,24,muted);
box(card,'Sampul wisata',1,73,348,261,'#36794D');icon(card,'park',153,182,44,sand);
box(card,'Kategori',13,85,85,29,green,15);icon(card,'park',23,92,15,sand);txt(card,'Wisata',42,90,50,12,600,sand);
txt(card,'Taman Suropati',17,352,236,18,600);txt(card,'Diposting 28 Okt 2026',17,381,245,13,400,muted);icon(card,'like',277,361,18,muted);txt(card,'128',299,360,39,14,600,muted);
txt(card,'Jalur masuknya landai dan guiding block\ntersedia dari trotoar sampai area taman. Toil…',17,411,319,14,400,muted,'left',23);
for(const [label,x,y,w,fg,bg] of [['Ramp landai',17,469,112,'#075985','#E0F2FE'],['Guiding block',137,469,121,'#92400E','#FEEDC7'],['Toilet aksesibel',17,506,135,deep,'#EEF4FE']]){box(card,label,x,y,w,30,bg,15);txt(card,label,x,y+5,w,12,600,fg,'center');}
button(card,'Lihat Detail',17,553,154,48,white,ink);button(card,'Navigasi',179,553,154,48);
circle(popup,'Tutup',322,8,48,'#534E47');icon(popup,'close',334,21,24,white);
action(popup,'Tutup',320,6,50,52,'map');action(popup,'Lihat Detail',37,643,154,48,'detail');action(popup,'Navigasi',199,643,154,48,'nav');
const nav=page('nav','09 • Navigasi / Taman Suropati');
const nm=map(nav,0,56,W,788,-66);
art(nm,'Rute jalan kaki / simulasi',0,-66,390,844,'<path d="M121 503L154 462 190 362Q200 338 224 332L218 298 224 239" fill="none" stroke="white" stroke-width="9" stroke-linejoin="round"/><path d="M121 503L154 462 190 362Q200 338 224 332L218 298 224 239" fill="none" stroke="#2563EB" stroke-width="5" stroke-linejoin="round"/>');parkPin(nm,224,173);userDot(nm,121,437,true);
bar(nav,'Navigasi','Taman Suropati');
box(nav,'Status lokasi',12,68,106,31,white,16,'#A6CDB3');circle(nav,'Aktif',23,80,8,'#15803D');txt(nav,'Lokasi live',38,74,76,12,600,'#15803D');
circle(nav,'Kompas',334,68,44,white);icon(nav,'compass',345,79,22,muted);
const panel=group(nav,'Panel navigasi · ringkas',0,529,390,315);
box(panel,'Permukaan panel',0,0,390,350,sand,24);box(panel,'Pegangan panel',173,8,44,4,'#D1CBC0',2);
txt(panel,'Navigasi live',20,27,195,18,600);txt(panel,'Akurasi ±8 m',222,31,148,14,400,muted,'right');
box(panel,'Manuver berikutnya',20,67,350,80,'#EAF0F9',16,'#C2D3F0');circle(panel,'Penanda manuver',36,85,44,route);icon(panel,'nav',47,96,22,white);
txt(panel,'120 m lagi',92,82,251,12,600,route);txt(panel,'Lurus di Jl. Teuku Umar',92,103,250,16,600);
for(const [x,k,label,val] of [[20,'directions','Jarak tersisa','450 m'],[199,'clock','Estimasi','6 menit']]){box(panel,label,x,159,171,69,white,16,line);icon(panel,k,x+12,172,16,deep);txt(panel,label,x+34,170,128,12,600,muted);txt(panel,val,x+12,193,146,16,600);}
icon(panel,'mute',20,254,24,deep);txt(panel,'Panduan suara',60,241,212,14,600);txt(panel,'Langkah baru dibacakan\notomatis.',60,261,220,14,400,muted,'left',20);box(panel,'Switch mati',319,250,51,31,'#E9E6E1',16,'#807B75',2);circle(panel,'Thumb',326,257,17,'#78716C');
// Stylised, deliberately static view through the camera: a paved ramp, tactile strip and handrails.
const parkScene=`<rect width="350" height="467" fill="#C9E1DC"/><circle cx="264" cy="65" r="35" fill="#F6E7BB"/>
<path d="M0 165Q40 106 78 133T151 113Q193 153 224 126T298 136Q322 113 350 118V242H0Z" fill="#96B7A2"/>
<path d="M0 177Q60 156 113 173T224 160 350 170V277H0Z" fill="#749982"/>
<path d="M0 215Q95 192 191 206T350 188V467H0Z" fill="#A5BA8E"/>
<g fill="#D2C0A2"><path d="m118 242 70-48 63-4 19 60z"/><path d="m340 196 10-3v43l-77 11z"/></g>
<path d="m164 212 91-5 84 260H-36z" fill="#A59E8A"/><path d="m175 211 72-3 69 259H-19z" fill="#DAD2BC"/>
<path d="m183 214 8-1-76 254H83z" fill="#D0A845"/><g fill="none" stroke="#F4CC5C" stroke-linecap="round"><path d="m185 214-92 253m95-253-85 253" stroke-width="2.5"/></g>
<g stroke="#BAAF98" stroke-width="1.4"><path d="m121 275 145-6m-173 38 183-8m-221 51 231-10m-282 71 298-14"/></g>
<g fill="#796E56"><path d="m35 100 7-3 8 150-9 5z"/><path d="m282 99 6-1 1 132-6 2z"/><path d="m105 100 4 1 4 102-5 5z"/><path d="m327 119 6 1 4 129-7-3z"/></g>
<g fill="#698F74"><ellipse cx="43" cy="96" rx="51" ry="52"/><ellipse cx="105" cy="106" rx="30" ry="32"/><ellipse cx="289" cy="102" rx="38" ry="34"/><ellipse cx="338" cy="123" rx="33" ry="43"/></g>
<g fill="#557F66"><ellipse cx="9" cy="72" rx="38" ry="44"/><ellipse cx="55" cy="68" rx="34" ry="30"/><ellipse cx="315" cy="87" rx="24" ry="25"/></g>
<g fill="#84A58A"><ellipse cx="35" cy="52" rx="28" ry="19"/><ellipse cx="277" cy="82" rx="24" ry="17"/><ellipse cx="95" cy="85" rx="16" ry="11"/></g>
<g fill="#B8C6A5"><path d="m0 335 59-32-22 35 46-13-48 39-35 5z"/><path d="m291 285 59-15v35l-47 4z"/></g>
<g stroke="#65766B" stroke-linecap="round" fill="none"><path d="m10 324 143-116m153 110-57-113" stroke-width="5"/><path d="m9 324 1 44m58-92 1 31m45-65v20m38-53v14m154 95 4 38m-29-84 2 28m-20-63 2 19m-15-50v12" stroke-width="4"/><path d="m13 338 141-122m154 119-59-122" stroke-width="2"/></g>
<g fill="#76836C"><rect x="267" y="179" width="24" height="5" rx="1"/><path d="m270 184 1 8h2v-8zm17 0v7h2v-7z"/></g>`;
function photo(p,x,y,w,h,thumb=false){
 const g=group(p,thumb?'Foto sampul · simulasi':'Pratinjau kamera · simulasi',x,y,w,h,thumb?10:16);
 const sh=w*467/350;art(g,'Ilustrasi jalur landai dan guiding block',0,(h-sh)/2,w,sh,parkScene,350,467);return g;
}
const camera=page('camera','10 • Buat Postingan / Kamera');
txt(camera,'Buat Postingan',20,16,350,20,600);txt(camera,'Ambil foto tempat atau pilih dari galeri.',20,48,350,14,400,muted);
photo(camera,20,128,350,466.67);
circle(camera,'Buka galeri',61.5,660,56,white,line);icon(camera,'gallery',76.5,675,26);
circle(camera,'Ambil foto',159,652,72,white,'#D6D1C9',4);circle(camera,'Shutter',168,661,54,blue);
circle(camera,'Ganti kamera',272.5,660,56,white,line);icon(camera,'flip',287.5,675,26);
action(camera,'Ambil foto',159,652,72,72,'form');action(camera,'Pilih foto contoh',62,660,56,56,'form');dock(camera,'Create');
const form=page('form','11 • Detail Postingan');bar(form,'Detail Postingan');photo(form,20,68,96,96,true);
box(form,'Tambah foto',124,68,96,96,white,10,line);icon(form,'camera',158,104,26,deep);icon(form,'plus',176,99,13,deep);
txt(form,'Foto pertama jadi sampul. Maksimal 3 foto.',20,172,350,14,400,muted);
function field(label,value,y,h){box(form,label,20,y,350,h,white,10,line);const lw=label.length*7.1+12;
 box(form,'Latar label',31,y-6,lw,14,sand);txt(form,label,35,y-9,lw,12,500,muted);txt(form,value,36,y+17,318,16,400,ink,'left',25);}
field('Nama tempat','Taman Suropati',217,57);field('Cerita, Detail Jalur / Tempat','Jalur masuk landai, dengan pegangan\ndan guiding block menuju taman.',287,107);
for(const [label,value,y] of [['Kategori Tempat','Wisata',410],['Fasilitas Disabilitas','Ramp landai',473]]){
 box(form,label,20,y,350,51,white,10,line);txt(form,label,33,y+13,170,16);txt(form,value,205,y+13,119,14,500,ink,'right');icon(form,'chevron',333,y+14,24,muted);}
txt(form,'Lokasi',20,544,350,14,600);const mini=group(form,'Lokasi kamu · peta statis',20,573,350,150,16);map(mini,-20,0,390,150,-166);
icon(mini,'pin',157,57,36,deep);circle(mini,'Perbarui lokasi',302,7,40,'#FEEDC7');icon(mini,'locate',312,17,20,'#78350F');
box(mini,'Label posisi',8,111,110,31,white,16);txt(mini,'Lokasi kamu',20,115,90,14);
button(form,'Posting',20,747,350,56);action(form,'Posting · demo',20,747,350,56,'home');

function svgBody(n,counter) {
 const tr=`transform="translate(${n.x||0} ${n.y||0})"`;
 if(n.type==='group'){const id='clip'+counter.i++;return `<g ${tr}><defs><clipPath id="${id}"><rect width="${n.w}" height="${n.h}" rx="${n.r}"/></clipPath></defs><g clip-path="url(#${id})">${n.children.map(c=>svgBody(c,counter)).join('')}</g></g>`;}
 if(n.type==='text'){const dx=n.align==='center'?n.w/2:n.align==='right'?n.w:0;return `<text ${tr} fill="${n.color}" font-family="Montserrat,Arial,sans-serif" font-weight="${n.weight}" font-size="${n.size}" text-anchor="${({left:'start',center:'middle',right:'end'})[n.align]}">${n.value.split('\n').map((l,i)=>`<tspan x="${dx}" y="${(n.lh-n.size)/2+n.size*.85+i*n.lh}">${esc(l)}</tspan>`).join('')}</text>`;}
 if(n.type==='box')return `<rect ${tr} width="${n.w}" height="${n.h}" rx="${n.r}" fill="${n.color}" opacity="${n.opacity}" ${n.stroke?`stroke="${n.stroke}" stroke-width="${n.sw}"`:''}/>`;
 return `<g ${tr}><g transform="scale(${n.w/n.vw} ${n.h/n.vh})">${n.svg}</g></g>`;
}
function svgPage(p){const counter={i:0};return `<svg xmlns="http://www.w3.org/2000/svg" width="${W}" height="${H}" viewBox="0 0 ${W} ${H}"><title>${esc(p.name)}</title><rect width="${W}" height="${H}" fill="${sand}"/>${p.children.map(n=>svgBody(n,counter)).join('')}</svg>`;}
async function install(){
 const p=figma.currentPage;
 const duplicate=pages.find(s=>p.children.some(n=>n.name===s.name));
 if(duplicate)throw new Error('Frame '+duplicate.name+' sudah ada di halaman ini. Impor dibatalkan agar tidak ada duplikat.');
 const available=(await figma.listAvailableFontsAsync()).map(f=>f.fontName);
 const fonts={};
 for(const [w,style] of [[400,'regular'],[500,'medium'],[600,'semibold']]){
  const find=(fam,s)=>available.find(f=>f.family===fam&&f.style.toLowerCase().replace(/[\s-]/g,'')===s);
  fonts[w]=find('Montserrat',style)||find('Inter',style)||find('Inter','regular');
  if(!fonts[w])throw new Error('Font Montserrat atau Inter tidak tersedia.');
 }
 await Promise.all(Object.values(fonts).map(f=>figma.loadFontAsync(f)));
 function paint(hex,opacity=1){const h=parseInt(hex.slice(1),16);return [{type:'SOLID',color:{r:(h>>16)/255,g:(h>>8&255)/255,b:(h&255)/255},opacity}];}
 const localPost=p.findAllWithCriteria({types:['COMPONENT']}).find(n=>n.name==='PostCard / Wisata');
 function build(parent,s){
  let n;
  if(s.type==='group'&&s.name==='PostCard / Wisata'&&localPost){n=localPost.createInstance();}
  else if(s.type==='group'){n=figma.createFrame();n.resize(s.w,s.h);n.fills=[];n.clipsContent=true;n.cornerRadius=s.r;for(const c of s.children)build(n,c);}
  else if(s.type==='box'){n=figma.createRectangle();n.resize(s.w,s.h);n.fills=paint(s.color,s.opacity);n.cornerRadius=s.r;if(s.stroke){n.strokes=paint(s.stroke);n.strokeWeight=s.sw;n.strokeAlign='INSIDE';}}
  else if(s.type==='text'){n=figma.createText();n.fontName=fonts[s.weight];n.fontSize=s.size;n.lineHeight={unit:'PIXELS',value:s.lh};n.fills=paint(s.color);n.characters=s.value;n.textAutoResize='HEIGHT';n.resize(s.w,s.h);n.textAlignHorizontal=s.align.toUpperCase();}
  else{n=figma.createNodeFromSvg(`<svg xmlns="http://www.w3.org/2000/svg" width="${s.w}" height="${s.h}" viewBox="0 0 ${s.vw} ${s.vh}">${s.svg}</svg>`);}
  n.name=s.name;parent.appendChild(n);n.x=s.x;n.y=s.y;return n;
 }
 const frames={}, existing=p.children.slice(), oldTargets={home:'01 •',detail:'02 •',search:'03 •',results:'04 •',profile:'06 •'};
 for(const k of Object.keys(oldTargets))frames[k]=existing.find(n=>n.type==='FRAME'&&n.name.startsWith(oldTargets[k]));
 const x=frames.home?frames.home.x:80,y=Math.max(0,...existing.map(n=>n.y+n.height))+96;
 const created=[];
 try{
  for(const [i,s] of pages.entries()){const f=figma.createFrame();created.push(f);f.name=s.name;f.resize(W,H);f.fills=paint(sand);f.clipsContent=true;p.appendChild(f);f.x=x+i*442;f.y=y;frames[s.key]=f;for(const c of s.children)build(f,c);}
  const wires=links.slice();
  for(const key of ['home','search','results','profile']){
   if(!frames[key])continue;
   const dockNode=frames[key].children.find(n=>/DockShell/.test(n.name));if(!dockNode)continue;
   wires.push({from:key,name:'Buka Peta',x:dockNode.x+209,y:dockNode.y+23,w:66,h:60,to:'map'},{from:key,name:'Buka kamera',x:dockNode.x+143,y:dockNode.y,w:64,h:64,to:'camera'});
  }
  for(const key of ['home','detail','results']){
   const f=frames[key];if(!f)continue;
   const target=f.findAllWithCriteria({types:['FRAME']}).find(n=>n.name===(key==='detail'?'Navigasi ke tempat':'Navigasi'));
   if(!target)continue;
   const view=f.children.find(n=>n.type==='FRAME'&&n.overflowDirection==='VERTICAL')||f;
   wires.push({from:key,parent:view,name:'Buka navigasi',x:target.absoluteTransform[0][2]-view.absoluteTransform[0][2],y:target.absoluteTransform[1][2]-view.absoluteTransform[1][2],w:target.width,h:target.height,to:'nav'});
  }
  for(const l of wires){if(!frames[l.from]||(l.to!=='BACK'&&!frames[l.to]))continue;
   const n=figma.createRectangle();created.push(n);n.name=l.name+' · prototipe';(l.parent||frames[l.from]).appendChild(n);n.resize(l.w,l.h);n.x=l.x;n.y=l.y;n.fills=paint(white,.001);
   const a=l.to==='BACK'?{type:'BACK'}:{type:'NODE',destinationId:frames[l.to].id,navigation:'NAVIGATE',transition:null,preserveScrollPosition:false};
   await n.setReactionsAsync([{trigger:{type:'ON_CLICK'},actions:[a]}]);
  }
  const screens=pages.map(s=>frames[s.key]);p.selection=screens;figma.viewport.scrollAndZoomIntoView(screens);
 }catch(e){for(const n of created.reverse())if(!n.removed)n.remove();throw e;}
}
if(typeof figma!=='undefined')install().then(()=>figma.closePlugin('5 frame AksesKu siap.')).catch(e=>figma.closePlugin(String(e.message||e)));
else if(typeof module!=='undefined'){
 const fs=require('fs'),path=require('path');const validKeys=new Set(pages.map(p=>p.key).concat(['BACK','home','detail','search','profile']));
 if(pages.length!==5||links.some(l=>!validKeys.has(l.to)||!pages.find(s=>s.key===l.from)||l.x<0||l.y<0||l.x+l.w>W||l.y+l.h>H))throw new Error('Invalid prototype links.');
 for(const p of pages){const svg=svgPage(p);if(/NaN|undefined/.test(svg))throw new Error('Invalid SVG '+p.key);fs.writeFileSync(path.join(__dirname,p.name.slice(0,2)+'-'+p.key+'.svg'),svg);}
}
