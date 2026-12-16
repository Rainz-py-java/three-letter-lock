# Codebreaker

A static Codebreaker game hosted on GitHub Pages. The published game runs in the browser and does not need a database, account, or server. Scores, streaks, daily bests, and achievements are saved locally in the browser.

## Play

Visit the published GitHub Pages site and start playing. Progress stays in that browser on that device.

## Optional Supabase backend

The live site is local-only. `supabase-setup.sql` is retained as an optional starting point if you later want to build a shared leaderboard with Supabase. It creates row-level security policies and aggregate leaderboard and rarity functions. Never put a Supabase secret or service-role key in website code.

