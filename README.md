# Codebreaker

Static game hosted on GitHub Pages, with optional Supabase authentication, a shared leaderboard, and achievement rarity.

## Connect the shared leaderboard

1. Create a Supabase project.
2. In the project dashboard, open **SQL Editor**, paste and run `supabase-setup.sql`.
3. Copy the project URL and the **publishable** API key from the project's Connect dialog.
4. Add those two public values to `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` in `index.html`.
5. Push the updated `index.html` to the repository's `main` branch. GitHub Pages will publish it.

Do not put a Supabase secret or service-role key in the website. The SQL uses row-level security so players can write their own scores and achievement unlocks; public functions return leaderboard summaries and aggregate rarity percentages. Player names and scores are public. Email addresses are not included in leaderboard responses.

Scores, achievements, streaks, and bests remain saved on each device as a local fallback. Shared features start working after the database is connected and deployed.

