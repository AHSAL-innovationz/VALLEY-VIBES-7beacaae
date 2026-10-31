import Link from "next/link";

export default function DashboardPage() {
  return <section><p className="eyebrow">Your space</p><h1>Welcome to Valley Vibes.</h1><p>Complete your profile and discovery preferences before browsing people. The next build will connect this shell to Supabase Auth and your private profile.</p><Link className="button" href="/profile">Set up profile</Link></section>;
}
