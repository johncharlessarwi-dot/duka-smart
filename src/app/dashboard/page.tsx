'use client';
import { useEffect,useMemo,useState } from 'react';
import { useRouter } from 'next/navigation';
import { Activity, BarChart3, Bell, Boxes, ClipboardList, CreditCard, Download, FileText, LayoutDashboard, LogOut, Package, Plus, Search, Settings, ShoppingCart, Users, Wifi, WifiOff } from 'lucide-react';
import { createClient } from '@/lib/supabase/client';\nimport { DashboardWorkspaceTools } from '@/components/dashboard-workspace-tools';

const modules = [
 {title:'Mauzo (POS)',detail:'Rekodi mauzo na toa risiti kwa mteja.',icon:ShoppingCart,tag:'Hatua inayofuata'},
 {title:'Bidhaa na stock',detail:'Panga bidhaa, bei na viwango vya stock.',icon:Package,tag:'Hatua inayofuata'},
 {title:'Madeni ya wateja',detail:'Fuatilia salio la wateja na malipo.',icon:Users,tag:'Hatua inayofuata'},
 {title:'Ripoti za biashara',detail:'Angalia mwenendo wa mauzo na faida.',icon:BarChart3,tag:'Hatua inayofuata'},
 {title:'Matumizi',detail:'Rekodi gharama za kila siku za duka.',icon:CreditCard,tag:'Hatua inayofuata'},
 {title:'Oda na manunuzi',detail:'Andaa orodha ya bidhaa za kuagiza.',icon:ClipboardList,tag:'Hatua inayofuata'},
 {title:'Watoa huduma',detail:'Hifadhi taarifa za suppliers wako.',icon:Boxes,tag:'Hatua inayofuata'},
 {title:'Wateja',detail:'Jenga orodha ya wateja na mawasiliano.',icon:Users,tag:'Hatua inayofuata'},
 {title:'Arifa za stock',detail:'Pata tahadhari bidhaa zinapokaribia kuisha.',icon:Bell,tag:'Hatua inayofuata'},
 {title:'Export na backup',detail:'Pakua taarifa za biashara kwa matumizi yako.',icon:Download,tag:'Hatua inayofuata'}
];

export default function DashboardPage(){
 const router=useRouter();
 const [phone,setPhone]=useState('');
 const [loading,setLoading]=useState(true);
 const [query,setQuery]=useState('');
 const [showGuide,setShowGuide]=useState(false);
 const [online,setOnline]=useState(true);
 useEffect(()=>{
  const supabase=createClient();
  let active=true;
  supabase.auth.getUser().then(({data,error})=>{
   if(!active)return;
   if(error||!data.user)router.replace('/login');
   else setPhone(data.user.phone??'');
   setLoading(false);
  });
  const update=()=>setOnline(navigator.onLine);
  update();
  window.addEventListener('online',update);
  window.addEventListener('offline',update);
  return()=>{active=false;window.removeEventListener('online',update);window.removeEventListener('offline',update)};
 },[router]);
 async function signOut(){await createClient().auth.signOut();router.replace('/login');router.refresh();}
 const visible=useMemo(()=>modules.filter(item=>(item.title+' '+item.detail).toLowerCase().includes(query.toLowerCase().trim())),[query]);
 if(loading)return <main className="grid min-h-screen place-items-center bg-[#f5f8f6] text-slate-500"><div className="text-center"><div className="mx-auto mb-3 size-8 animate-spin rounded-full border-4 border-emerald-200 border-t-emerald-700"/><p>Inapakia akaunti salama…</p></div></main>;
 return <main className="min-h-screen bg-[#f5f8f6] px-4 py-6 text-[#17231f] sm:px-8 sm:py-10">
  <div className="mx-auto max-w-6xl">
   <header className="flex flex-wrap items-center justify-between gap-4">
    <div className="flex items-center gap-3"><div className="grid size-12 place-items-center rounded-2xl bg-emerald-700 text-xl font-black text-white shadow-lg shadow-emerald-900/10">D</div><div><p className="text-xs font-black uppercase tracking-[.22em] text-emerald-700">DukaSmart</p><h1 className="text-2xl font-black tracking-tight sm:text-3xl">Karibu dukani</h1></div></div>
    <div className="flex items-center gap-2"><span className={online?'inline-flex items-center gap-2 rounded-full bg-emerald-50 px-3 py-2 text-xs font-bold text-emerald-800':'inline-flex items-center gap-2 rounded-full bg-amber-50 px-3 py-2 text-xs font-bold text-amber-800'}>{online?<Wifi size={14}/>:<WifiOff size={14}/>} {online?'Uko online':'Huna intaneti'}</span><button onClick={signOut} className="flex min-h-11 items-center gap-2 rounded-xl border border-slate-300 bg-white px-4 py-2 text-sm font-semibold transition hover:border-emerald-600 hover:text-emerald-800"><LogOut size={16}/> Toka</button></div>
   </header>
   <section className="mt-7 overflow-hidden rounded-3xl bg-gradient-to-br from-[#0b4d38] via-[#087f5b] to-[#16a078] p-6 text-white shadow-xl shadow-emerald-900/10 sm:p-8">
    <div className="flex flex-wrap items-start justify-between gap-5"><div><span className="rounded-full border border-white/25 bg-white/10 px-3 py-1 text-[11px] font-bold uppercase tracking-widest">Stage A · Akaunti</span><h2 className="mt-4 max-w-xl text-3xl font-black tracking-tight sm:text-4xl">Biashara yako, kwa mpangilio.</h2><p className="mt-3 max-w-xl text-sm leading-6 text-emerald-50">Akaunti imethibitishwa. Tunajenga hatua kwa hatua mfumo wa kusimamia duka lako hata intaneti inapokatika.</p></div><div className="grid size-16 place-items-center rounded-2xl border border-white/20 bg-white/10"><LayoutDashboard size={30}/></div></div>
    <div className="mt-6 flex flex-wrap items-center gap-3"><span className="rounded-xl bg-white/15 px-4 py-3 text-sm"><b className="block text-[10px] uppercase tracking-wider text-emerald-100">Akaunti</b>{phone||'Imethibitishwa'}</span><span className="rounded-xl bg-white/15 px-4 py-3 text-sm"><b className="block text-[10px] uppercase tracking-wider text-emerald-100">Usalama</b>OTP imethibitishwa</span><button onClick={()=>setShowGuide(value=>!value)} className="min-h-11 rounded-xl bg-white px-4 py-3 text-sm font-extrabold text-emerald-900 hover:bg-emerald-50">{showGuide?'Ficha mwongozo':'Angalia mwongozo'}</button></div>
   </section>
   {showGuide&&<section className="mt-4 rounded-2xl border border-emerald-200 bg-white p-5" aria-live="polite"><h3 className="font-extrabold">Jinsi ya kuanza</h3><ol className="mt-3 grid gap-2 text-sm text-slate-600 sm:grid-cols-3"><li><b className="text-emerald-700">01.</b> Thibitisha namba yako ya simu.</li><li><b className="text-emerald-700">02.</b> Andaa taarifa za duka lako.</li><li><b className="text-emerald-700">03.</b> Subiri moduli za biashara zitolewe.</li></ol></section>}
   <DashboardWorkspaceTools query={query} setQuery={setQuery}/>\n   <section className="mt-7 grid gap-3 sm:grid-cols-3">
    <article className="rounded-2xl border border-emerald-100 bg-white p-5"><div className="flex items-center justify-between text-emerald-700"><FileText size={19}/><span className="text-xs font-bold">01</span></div><p className="mt-4 text-xs font-bold uppercase tracking-wider text-slate-500">Hatua ya sasa</p><p className="mt-1 text-lg font-black">Usajili wa akaunti</p><span className="mt-3 inline-flex rounded-full bg-emerald-50 px-3 py-1 text-xs font-bold text-emerald-800">Imekamilika</span></article>
    <article className="rounded-2xl border border-slate-200 bg-white p-5"><div className="flex items-center justify-between text-slate-400"><Package size={19}/><span className="text-xs font-bold">02</span></div><p className="mt-4 text-xs font-bold uppercase tracking-wider text-slate-500">Hatua inayofuata</p><p className="mt-1 text-lg font-black">Bidhaa na stock</p><span className="mt-3 inline-flex rounded-full bg-amber-50 px-3 py-1 text-xs font-bold text-amber-800">Inapangwa</span></article>
    <article className="rounded-2xl border border-slate-200 bg-white p-5"><div className="flex items-center justify-between text-slate-400"><Activity size={19}/><span className="text-xs font-bold">03</span></div><p className="mt-4 text-xs font-bold uppercase tracking-wider text-slate-500">Ufuatiliaji</p><p className="mt-1 text-lg font-black">Mauzo na ripoti</p><span className="mt-3 inline-flex rounded-full bg-slate-100 px-3 py-1 text-xs font-bold text-slate-600">Bado haijawashwa</span></article>
   </section>
   <section className="mt-9">
    <div className="flex flex-wrap items-end justify-between gap-4"><div><p className="text-xs font-black uppercase tracking-[.2em] text-emerald-700">Kituo cha biashara</p><h2 className="mt-1 text-2xl font-black tracking-tight">Moduli za DukaSmart</h2><p className="mt-1 text-sm text-slate-500">Tafuta huduma unayotaka. Moduli zitawezeshwa baada ya hatua ya msingi.</p></div><label className="relative block w-full sm:w-72"><Search className="absolute left-3 top-3.5 text-slate-400" size={17}/><input value={query} onChange={e=>setQuery(e.target.value)} id="duka-module-search" placeholder="Tafuta moduli..." className="min-h-11 w-full rounded-xl border border-slate-300 bg-white pl-10 pr-3 text-sm outline-none focus:border-emerald-600 focus:ring-2 focus:ring-emerald-100"/></label></div>
    <div className="mt-5 grid gap-3 sm:grid-cols-2 lg:grid-cols-3">
     {visible.map((item,index)=>{const Icon=item.icon;return <article key={item.title} className="group rounded-2xl border border-slate-200 bg-white p-5 transition duration-200 hover:-translate-y-1 hover:border-emerald-300 hover:shadow-lg hover:shadow-emerald-900/5"><div className="flex items-start justify-between"><span className="grid size-11 place-items-center rounded-xl bg-emerald-50 text-emerald-800 transition group-hover:bg-emerald-700 group-hover:text-white"><Icon size={20}/></span><span className="rounded-full bg-slate-100 px-2.5 py-1 text-[10px] font-bold text-slate-500">{item.tag}</span></div><h3 className="mt-4 font-extrabold">{item.title}</h3><p className="mt-1 min-h-10 text-sm leading-5 text-slate-500">{item.detail}</p><div className="mt-4 flex items-center justify-between border-t border-slate-100 pt-3 text-xs text-slate-400"><span>Moduli {String(index+1).padStart(2,'0')}</span><span>Inatengenezwa</span></div></article>})}
     {visible.length===0&&<p className="col-span-full rounded-xl border border-dashed border-slate-300 bg-white p-8 text-center text-sm text-slate-500">Hakuna moduli iliyopatikana kwa utafutaji huo.</p>}
    </div>
   </section>
   <footer className="mt-10 flex flex-wrap items-center justify-between gap-3 border-t border-slate-200 py-5 text-xs text-slate-500"><span>DukaSmart · Usimamizi wa biashara Tanzania</span><span>Hatua A · Authentication foundation</span></footer>
  </div>
 </main>;
}
