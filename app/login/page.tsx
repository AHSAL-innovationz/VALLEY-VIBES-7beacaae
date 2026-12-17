import Link from "next/link";

export default function LoginPage() { return <section><p className="eyebrow">Welcome back</p><h1>Sign in safely.</h1><p>Authentication is powered by Supabase. The first implementation pass keeps this screen deliberately simple while age and consent onboarding are added.</p><div className="card"><h2>Auth setup</h2><p>Configure the Supabase URL and anonymous key from <code>.env.example</code>, then connect the email or OAuth provider you choose.</p><Link className="button" href="/dashboard">Continue to dashboard</Link></div></section>; }
