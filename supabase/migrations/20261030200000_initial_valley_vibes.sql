-- Valley Vibes initial schema
-- Privacy defaults: profiles are only discoverable when visible and age/consent checks pass.
create extension if not exists "pgcrypto";

create type public.profile_visibility as enum ('visible', 'paused', 'hidden');
create type public.invite_status as enum ('pending', 'accepted', 'declined', 'expired');
create type public.report_status as enum ('open', 'reviewing', 'resolved', 'dismissed');

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null check (char_length(display_name) between 1 and 80),
  birth_date date not null,
  age_verified_at timestamptz,
  consent_confirmed_at timestamptz,
  broad_area text,
  bio text check (char_length(bio) <= 1000),
  interests text[] not null default '{}',
  visibility public.profile_visibility not null default 'hidden',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (birth_date <= (current_date - interval '18 years')::date)
);

create table public.preferences (
  profile_id uuid primary key references public.profiles(id) on delete cascade,
  min_age smallint not null default 18 check (min_age between 18 and 120),
  max_age smallint not null default 120 check (max_age between 18 and 120),
  preferred_area text,
  relationship_intent text check (char_length(relationship_intent) <= 80),
  updated_at timestamptz not null default now(),
  check (min_age <= max_age)
);

create table public.blocks (
  blocker_id uuid not null references public.profiles(id) on delete cascade,
  blocked_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (blocker_id, blocked_id),
  check (blocker_id <> blocked_id)
);

create table public.matches (
  id uuid primary key default gen_random_uuid(),
  member_a uuid not null references public.profiles(id) on delete cascade,
  member_b uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  check (member_a < member_b),
  unique (member_a, member_b)
);

create table public.conversations (
  id uuid primary key default gen_random_uuid(),
  match_id uuid not null unique references public.matches(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table public.conversation_members (
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  profile_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (conversation_id, profile_id)
);

create table public.messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  sender_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 5000),
  created_at timestamptz not null default now(),
  check (body = btrim(body))
);

create table public.moment_invites (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.conversations(id) on delete cascade,
  inviter_id uuid not null references public.profiles(id) on delete cascade,
  invitee_id uuid not null references public.profiles(id) on delete cascade,
  status public.invite_status not null default 'pending',
  expires_at timestamptz not null default (now() + interval '90 seconds'),
  responded_at timestamptz,
  created_at timestamptz not null default now(),
  check (inviter_id <> invitee_id)
);

create unique index one_pending_moment_per_conversation
  on public.moment_invites (conversation_id) where status = 'pending';

create table public.reports (
  id uuid primary key default gen_random_uuid(),
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  reported_profile_id uuid not null references public.profiles(id) on delete cascade,
  conversation_id uuid references public.conversations(id) on delete set null,
  reason text not null check (char_length(reason) between 1 and 200),
  details text check (char_length(details) <= 4000),
  status public.report_status not null default 'open',
  created_at timestamptz not null default now(),
  resolved_at timestamptz,
  check (reporter_id <> reported_profile_id)
);

create table public.safety_events (
  id uuid primary key default gen_random_uuid(),
  profile_id uuid references public.profiles(id) on delete set null,
  event_type text not null check (char_length(event_type) between 1 and 80),
  metadata jsonb not null default '{}',
  created_at timestamptz not null default now()
);

create index profiles_visible_idx on public.profiles (visibility, age_verified_at, consent_confirmed_at);
create index messages_conversation_created_idx on public.messages (conversation_id, created_at);
create index reports_status_created_idx on public.reports (status, created_at);

create or replace function public.set_updated_at() returns trigger language plpgsql security invoker as $$
begin new.updated_at = now(); return new; end; $$;
create trigger profiles_set_updated_at before update on public.profiles for each row execute function public.set_updated_at();
create trigger preferences_set_updated_at before update on public.preferences for each row execute function public.set_updated_at();

create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, display_name, birth_date)
  values (new.id, coalesce(new.raw_user_meta_data ->> 'display_name', 'New member'), coalesce((new.raw_user_meta_data ->> 'birth_date')::date, '1900-01-01'))
  on conflict (id) do nothing;
  return new;
end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

alter table public.profiles enable row level security;
alter table public.preferences enable row level security;
alter table public.blocks enable row level security;
alter table public.matches enable row level security;
alter table public.conversations enable row level security;
alter table public.conversation_members enable row level security;
alter table public.messages enable row level security;
alter table public.moment_invites enable row level security;
alter table public.reports enable row level security;
alter table public.safety_events enable row level security;

create policy "profiles are readable by owner or eligible discovery"
  on public.profiles for select to authenticated
  using (id = auth.uid() or (visibility = 'visible' and age_verified_at is not null and consent_confirmed_at is not null));
create policy "members can update their own profile"
  on public.profiles for update to authenticated using (id = auth.uid()) with check (id = auth.uid());
create policy "members can insert their own profile"
  on public.profiles for insert to authenticated with check (id = auth.uid());

create policy "owners manage preferences" on public.preferences for all to authenticated using (profile_id = auth.uid()) with check (profile_id = auth.uid());
create policy "owners manage blocks" on public.blocks for all to authenticated using (blocker_id = auth.uid()) with check (blocker_id = auth.uid() and blocker_id <> blocked_id);

create policy "match members can read matches" on public.matches for select to authenticated using (member_a = auth.uid() or member_b = auth.uid());
create policy "conversation members can read membership" on public.conversation_members for select to authenticated using (profile_id = auth.uid() or exists (select 1 from public.conversation_members cm where cm.conversation_id = conversation_id and cm.profile_id = auth.uid()));
create policy "conversation members can read conversations" on public.conversations for select to authenticated using (exists (select 1 from public.conversation_members cm where cm.conversation_id = id and cm.profile_id = auth.uid()));
create policy "conversation members can read messages" on public.messages for select to authenticated using (exists (select 1 from public.conversation_members cm where cm.conversation_id = messages.conversation_id and cm.profile_id = auth.uid()));
create policy "conversation members can send messages" on public.messages for insert to authenticated with check (sender_id = auth.uid() and exists (select 1 from public.conversation_members cm where cm.conversation_id = messages.conversation_id and cm.profile_id = auth.uid()));
create policy "conversation members can read invites" on public.moment_invites for select to authenticated using (inviter_id = auth.uid() or invitee_id = auth.uid());
create policy "invitees can respond to pending invites" on public.moment_invites for update to authenticated using (invitee_id = auth.uid() and status = 'pending' and expires_at > now()) with check (invitee_id = auth.uid() and status in ('accepted', 'declined'));
create policy "members can create invites" on public.moment_invites for insert to authenticated with check (inviter_id = auth.uid() and exists (select 1 from public.conversation_members cm where cm.conversation_id = moment_invites.conversation_id and cm.profile_id = auth.uid()));
create policy "reporters can create and read own reports" on public.reports for insert to authenticated with check (reporter_id = auth.uid());
create policy "reporters can read own reports" on public.reports for select to authenticated using (reporter_id = auth.uid());
create policy "members can create own safety events" on public.safety_events for insert to authenticated with check (profile_id = auth.uid());
