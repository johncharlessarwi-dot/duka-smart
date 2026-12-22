import Link from 'next/link';
export default function NotFound() {
  return <main className="grid min-h-screen place-items-center p-6"><section className="max-w-md text-center"><p className="text-sm font-bold text-emerald-700">DUKASMART</p><h1 className="mt-3 text-4xl font-black">Ukurasa haujapatikana</h1><p className="mt-3 text-slate-600">Kiungo hiki hakipo au kimehamishwa.</p><Link href="/" className="mt-6 inline-flex rounded-xl bg-emerald-700 px-5 py-3 font-bold text-white">Rudi mwanzo</Link></section></main>;
}
