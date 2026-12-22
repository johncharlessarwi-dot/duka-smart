'use client';
import { useEffect,useState } from 'react';
import { useRouter } from 'next/navigation';
import { LogOut } from 'lucide-react';
import { createClient } from '@/lib/supabase/client';
export default function DashboardPage(){
 const router=useRouter(); const [phone,setPhone]=useState(''); const [loading,setLoading]=useState(true);
 useEffect(()=>{const supabase=createClient();supabase.auth.getUser().then(({data,error})=>{if(error||!data.user)router.replace('/login');else setPhone(data.user.phone??'');setLoading(false);});},[router]);
 async function signOut(){await createClient().auth.signOut();router.replace('/login');router.refresh();}
 if(loading)return <main className="grid min-h-screen place-items-center text-slate-500">Inapakia akaunti…</main>;
 return <main className="min-h-screen p-6 sm:p-10"><header className="mx-auto flex max-w-5xl items-center justify-between"><div><p className="font-bold text-emerald-700">DukaSmart</p><h1 className="mt-1 text-3xl font-black">Karibu dukani</h1></div><button onClick={signOut} className="flex items-center gap-2 rounded-xl border border-slate-300 bg-white px-4 py-2 text-sm font-semibold"><LogOut size={16}/> Toka</button></header><section className="mx-auto mt-8 max-w-5xl rounded-2xl border border-emerald-100 bg-white p-6"><p className="text-sm font-semibold text-emerald-700">STAGE A · AUTHENTICATION</p><h2 className="mt-3 text-xl font-bold">Akaunti imethibitishwa</h2><p className="mt-2 text-slate-600">{phone}</p><p className="mt-4 text-sm leading-6 text-slate-500">Umeingia salama. Hatua inayofuata itaanza usimamizi wa bidhaa na stock. Vipengele vya POS, madeni na ripoti bado havijajengwa.</p></section></main>;
}
