import Link from "next/link";

const pillars = [
  ["Consent-first", "Every connection is mutual. Moment Right invitations expire and cannot be replayed."],
  ["Privacy by design", "Discovery uses broad areas, not exact locations. Your controls stay yours."],
  ["Safety tools", "Block, report, and moderation workflows are built into the core experience."],
];

export default function HomePage() {
  return <>
    <p className="eyebrow">Central Valley social discovery · 18+ only</p>
    <h1>Open-minded meets like-minded.</h1>
    <p>Valley Vibes is a safer way for adults across the Central Valley to find meaningful connection—with clear consent, privacy boundaries, and practical safety controls at every step.</p>
    <p><Link className="button" href="/login">Create your profile</Link></p>
    <section className="card-grid" aria-label="Valley Vibes principles">
      {pillars.map(([title, body]) => <article className="card" key={title}><span className="eyebrow">{title}</span><h3>{title}</h3><p>{body}</p></article>)}
    </section>
  </>;
}
