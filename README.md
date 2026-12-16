# Codebreaker

Static game hosted on GitHub Pages, connected to Supabase for accounts, a shared leaderboard, and achievement rarity.

## Play

Visit the published GitHub Pages site and create an account from the in-game **Sign in** button. Public leaderboard entries show player names and scores. Email addresses are not included in leaderboard responses.

## Database setup

The published site is connected to its Supabase project. For a separate copy of the game:

1. Create a Supabase project.
2. In the project dashboard, open **SQL Editor**, paste and run `supabase-setup.sql`.
3. Set that project's URL and **publishable** API key in `index.html`.
4. Publish the updated file.

Never put a Supabase secret or service-role key in website code. The SQL enables row-level security; signed-in players can access only their own records, while public functions return leaderboard summaries and aggregate achievement rarity.

Scores, achievements, streaks, and bests also remain saved on each device as a local fallback.

