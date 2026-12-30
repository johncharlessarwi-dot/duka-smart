import type { Metadata } from 'next';
import './globals.css';
export const metadata: Metadata = { title:'DukaSmart — Duka lako, kwa urahisi', description:'Mfumo wa mauzo na usimamizi wa duka unaofanya kazi hata bila intaneti.', manifest:'/manifest.json', applicationName:'DukaSmart' };
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="sw"><body>
        <script src="/christmas-theme/christmas-theme.js" defer />{children}</body></html>; }
