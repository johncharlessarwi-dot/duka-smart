'use client';

import { type FormEvent, useState } from 'react';
import { useRouter } from 'next/navigation';
import { ArrowRight, CheckCircle2, LoaderCircle, LockKeyhole, Smartphone } from 'lucide-react';
import { createClient } from '@/lib/supabase/client';
import { normalizeTanzaniaPhone } from '@/lib/auth/phone';

type Step = 'phone' | 'otp' | 'profile';
function normalizeTzPhone(value: string) {
  const digits = value.replace(/[^\d+]/g, '');
  if (/^0[67]\d{8}$/.test(digits)) return `+255${digits.slice(1)}`;
  if (/^255[67]\d{8}$/.test(digits)) return `+${digits}`;
  if (/^\+255[67]\d{8}$/.test(digits)) return digits;
  return null;
}

export default function LoginPage() {
  const router = useRouter();
  const [step,setStep] = useState<Step>('phone');
  const [phone,setPhone] = useState('');
  const [otp,setOtp] = useState('');
  const [fullName,setFullName] = useState('');
  const [shopName,setShopName] = useState('');
  const [error,setError] = useState('');
  const [notice,setNotice] = useState('');
  const [busy,setBusy] = useState(false);

  async function requestOtp(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setError(''); setNotice('');
    const normalized = normalizeTzPhone(phone);
    if (!normalized) { setError('Weka namba sahihi ya Tanzania, mfano 0712 345 678.'); return; }
    setBusy(true);
    try {
      const {error:authError} = await createClient().auth.signInWithOtp({phone:normalized});
      if (authError) throw authError;
      setPhone(normalized); setStep('otp'); setNotice('Tumetuma msimbo wa uthibitisho kwenye simu yako.');
    } catch(e) { setError(e instanceof Error ? e.message : 'Imeshindikana kutuma OTP. Jaribu tena.'); }
    finally { setBusy(false); }
  }

  async function verifyOtp(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setError(''); setNotice('');
    if (!/^\d{6}$/.test(otp)) { setError('OTP lazima iwe na tarakimu 6.'); return; }
    setBusy(true);
    try {
      const supabase = createClient();
      const {data,error:authError} = await supabase.auth.verifyOtp({phone,token:otp,type:'sms'});
      if (authError) throw authError;
      const userId = data.user?.id;
      if (userId) {
        const {data:membership,error:membershipError} = await supabase.from('users').select('user_id').eq('user_id',userId).maybeSingle();
        if (membershipError) throw membershipError;
        if (membership) { router.replace('/dashboard'); router.refresh(); return; }
      }
      setStep('profile'); setNotice('Namba imethibitishwa. Kamilisha taarifa za duka lako.');
    } catch(e) { setError(e instanceof Error ? e.message : 'OTP si sahihi au muda wake umeisha.'); }
    finally { setBusy(false); }
  }

  async function createShop(event: FormEvent<HTMLFormElement>) {
    event.preventDefault(); setError(''); setNotice('');
    if (fullName.trim().length < 2 || shopName.trim().length < 2) { setError('Jina lako na jina la duka vinahitajika.'); return; }
    setBusy(true);
    try {
      const {error:rpcError} = await createClient().rpc('bootstrap_shop',{p_shop_name:shopName.trim(),p_full_name:fullName.trim()});
      if (rpcError) throw rpcError;
      router.replace('/dashboard'); router.refresh();
    } catch(e) { setError(e instanceof Error ? e.message : 'Imeshindikana kuanzisha duka.'); }
    finally { setBusy(false); }
  }

  return <main className="min-h-screen px-5 py-10 sm:grid sm:place-items-center"><div className="mx-auto w-full max-w-md">
    <a href="/" className="inline-flex items-center gap-3"><span className="grid size-12 place-items-center rounded-xl bg-emerald-700 text-xl font-black text-white">D</span><span><strong className="block text-lg">DukaSmart</strong><small className="text-slate-500">Biashara yako, kwa urahisi</small></span></a>
    <section className="mt-9 rounded-3xl border border-slate-200 bg-white p-6 shadow-xl shadow-slate-900/5 sm:p-8">
      <div className="mb-6 grid size-12 place-items-center rounded-2xl bg-emerald-50 text-emerald-700">{step==='phone'?<Smartphone/>:<LockKeyhole/>}</div>
      <p className="text-sm font-bold text-emerald-700">{step==='phone'?'KARIBU DUKASMART':step==='otp'?'THIBITISHA NAMBA':'SANIDI DUKA'}</p>
      <h1 className="mt-2 text-3xl font-black">{step==='phone'?'Ingia kwa simu':step==='otp'?'Weka OTP yako':'Karibu dukani'}</h1>
      <p className="mt-2 leading-6 text-slate-500">{step==='phone'?'Tumia namba yako ya simu. Tutakutumia msimbo wa mara moja.':step==='otp'?`Msimbo umetumwa kwa ${phone}.`:'Tengeneza wasifu wa mmiliki na duka lako ili kuanza.'}</p>
      {step==='phone' ? <form onSubmit={requestOtp} className="mt-7 space-y-4">
        <label className="block text-sm font-semibold">Namba ya simu<input autoComplete="tel" inputMode="tel" value={phone} onChange={e=>setPhone(e.target.value)} placeholder="0712 345 678" className="mt-2 w-full rounded-xl border border-slate-300 px-4 py-3 outline-none focus:border-emerald-600 focus:ring-4 focus:ring-emerald-100"/></label>
        <button disabled={busy} className="flex w-full items-center justify-center gap-2 rounded-xl bg-emerald-700 px-4 py-3.5 font-bold text-white disabled:opacity-60">{busy?<LoaderCircle className="animate-spin" size={18}/>:null}Tuma OTP <ArrowRight size={18}/></button>
      </form> : step==='otp' ? <form onSubmit={verifyOtp} className="mt-7 space-y-4">
        <label className="block text-sm font-semibold">OTP ya tarakimu 6<input autoComplete="one-time-code" inputMode="numeric" maxLength={6} value={otp} onChange={e=>setOtp(e.target.value.replace(/\D/g,'').slice(0,6))} placeholder="000000" className="mt-2 w-full rounded-xl border border-slate-300 px-4 py-3 text-center text-2xl font-bold tracking-[.5em] outline-none focus:border-emerald-600 focus:ring-4 focus:ring-emerald-100"/></label>
        <button disabled={busy} className="flex w-full items-center justify-center gap-2 rounded-xl bg-emerald-700 px-4 py-3.5 font-bold text-white disabled:opacity-60">{busy?<LoaderCircle className="animate-spin" size={18}/>:<CheckCircle2 size={18}/>}Thibitisha na uendelee</button>
        <button type="button" onClick={()=>{setStep('phone');setOtp('');setError('');setNotice('');}} className="w-full py-2 text-sm font-semibold text-slate-600">Badili namba ya simu</button>
      </form> : <form onSubmit={createShop} className="mt-7 space-y-4">
        <label className="block text-sm font-semibold">Jina lako<input value={fullName} onChange={e=>setFullName(e.target.value)} placeholder="Mfano: Asha Mushi" className="mt-2 w-full rounded-xl border border-slate-300 px-4 py-3 outline-none focus:border-emerald-600 focus:ring-4 focus:ring-emerald-100"/></label>
        <label className="block text-sm font-semibold">Jina la duka<input value={shopName} onChange={e=>setShopName(e.target.value)} placeholder="Mfano: Asha Mini Market" className="mt-2 w-full rounded-xl border border-slate-300 px-4 py-3 outline-none focus:border-emerald-600 focus:ring-4 focus:ring-emerald-100"/></label>
        <button disabled={busy} className="flex w-full items-center justify-center gap-2 rounded-xl bg-emerald-700 px-4 py-3.5 font-bold text-white disabled:opacity-60">{busy?<LoaderCircle className="animate-spin" size={18}/>:null}Fungua duka <ArrowRight size={18}/></button>
      </form>}
      {notice&&<p role="status" className="mt-4 rounded-xl bg-emerald-50 p-3 text-sm text-emerald-800">{notice}</p>}
      {error&&<p role="alert" className="mt-4 rounded-xl bg-red-50 p-3 text-sm text-red-700">{error}</p>}
    </section>
    <p className="mt-6 text-center text-xs leading-5 text-slate-500">OTP inathibitishwa na Supabase Auth. Usimpe mtu mwingine msimbo wako.</p>
  </div></main>;
}
