-- Codebreaker shared leaderboard and achievement rarity
-- Run this once in the Supabase SQL Editor for the Codebreaker project.

create table if not exists public.player_profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  username text not null unique check (username ~ '^[A-Za-z0-9_]{3,18}$'),
  created_at timestamptz not null default now()
);

create table if not exists public.game_scores (
  id bigint generated always as identity primary key,
  user_id uuid not null references auth.users(id) on delete cascade,
  mode text not null check (mode in ('random','words')),
  difficulty text not null check (difficulty in ('rookie','agent','elite','legend')),
  score integer not null check (score between 0 and 5000),
  attempts integer not null check (attempts between 1 and 10),
  duration_seconds integer not null check (duration_seconds between 0 and 3600),
  daily_date date,
  played_on date not null,
  created_at timestamptz not null default now()
);
create index if not exists game_scores_created_idx on public.game_scores(created_at desc);
create index if not exists game_scores_mode_difficulty_idx on public.game_scores(mode,difficulty,score desc);

create table if not exists public.player_achievements (
  user_id uuid not null references auth.users(id) on delete cascade,
  achievement_id text not null check (achievement_id in ('first','clean','bullseye','speed','legend','wordsmith','cipher','allrounder','onfire','daily')),
  unlocked_at timestamptz not null default now(),
  primary key (user_id, achievement_id)
);

create or replace function public.create_player_profile()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.player_profiles(user_id, username)
  values (
    new.id,
    coalesce(nullif(new.raw_user_meta_data->>'username',''), 'Player' || substr(new.id::text,1,8))
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created_profile on auth.users;
create trigger on_auth_user_created_profile
after insert on auth.users
for each row execute function public.create_player_profile();

alter table public.player_profiles enable row level security;
alter table public.game_scores enable row level security;
alter table public.player_achievements enable row level security;

-- Public reads go through aggregate RPCs below. Players can only edit their own account data.
drop policy if exists "Profiles are readable by owner" on public.player_profiles;
create policy "Profiles are readable by owner" on public.player_profiles
  for select to authenticated using (auth.uid() = user_id);
drop policy if exists "Players update own profile" on public.player_profiles;
create policy "Players update own profile" on public.player_profiles
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);

drop policy if exists "Players add own scores" on public.game_scores;
create policy "Players add own scores" on public.game_scores
  for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "Players update own scores" on public.game_scores;
create policy "Players update own scores" on public.game_scores
  for update to authenticated using (auth.uid() = user_id) with check (auth.uid() = user_id);
drop policy if exists "Players read own scores" on public.game_scores;
create policy "Players read own scores" on public.game_scores
  for select to authenticated using (auth.uid() = user_id);

drop policy if exists "Players add own achievements" on public.player_achievements;
create policy "Players add own achievements" on public.player_achievements
  for insert to authenticated with check (auth.uid() = user_id);
drop policy if exists "Players read own achievements" on public.player_achievements;
create policy "Players read own achievements" on public.player_achievements
  for select to authenticated using (auth.uid() = user_id);

-- The leaderboard exposes only usernames and aggregate scores, never email addresses or user IDs.
create or replace function public.get_global_leaderboard(
  p_period text default 'all',
  p_mode text default null,
  p_difficulty text default null,
  p_day date default current_date
)
returns table (place bigint, username text, score integer, mode text, difficulty text)
language sql
stable
security definer
set search_path = public
as $$
  select row_number() over (order by max(s.score) desc, min(s.created_at) asc) as place,
         p.username,
         max(s.score)::integer as score,
         s.mode,
         s.difficulty
  from public.game_scores s
  join public.player_profiles p on p.user_id = s.user_id
  where (p_period <> 'today' or s.played_on = p_day)
    and (p_mode is null or s.mode = p_mode)
    and (p_difficulty is null or s.difficulty = p_difficulty)
  group by p.username, s.mode, s.difficulty
  order by score desc, username asc
  limit 10;
$$;

create or replace function public.get_achievement_rarity()
returns table (achievement_id text, unlocked_players bigint, total_players bigint, rarity_percent numeric)
language sql stable security definer set search_path = public as $$
  with achievement_types(achievement_id) as (
    values ('first'),('clean'),('bullseye'),('speed'),('legend'),('wordsmith'),('cipher'),('allrounder'),('onfire'),('daily')
  ),
  population as (select count(*)::bigint as total from public.player_profiles),
  unlocked as (
    select a.achievement_id, count(distinct a.user_id)::bigint as count
    from public.player_achievements a group by a.achievement_id
  )
  select types.achievement_id, coalesce(unlocked.count,0), population.total,
         case when population.total = 0 then 0::numeric
              else round(100.0 * coalesce(unlocked.count,0) / population.total, 1) end
  from achievement_types types
  cross join population
  left join unlocked on unlocked.achievement_id = types.achievement_id
  order by types.achievement_id;
$$;

grant usage on schema public to anon, authenticated;
grant select, insert, update on public.player_profiles to authenticated;
grant select, insert, update on public.game_scores to authenticated;
grant select, insert on public.player_achievements to authenticated;
grant usage, select on sequence public.game_scores_id_seq to authenticated;
grant execute on function public.get_global_leaderboard(text,text,text,date) to anon, authenticated;
grant execute on function public.get_achievement_rarity() to anon, authenticated;



