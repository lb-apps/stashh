#!/bin/sh
# Xcode Cloud runs this after it clones the repository. Config/*.plist is not in git, so the
# production one is written here; the two Supabase values are the workflow's environment variables.
set -eu
cd "$(dirname "$0")/.."

config=Config/Production.plist
cp Config/Production.plist.example "$config"
plutil -replace APIBaseURL -string "https://api.stashh.me/api/v1" "$config"
plutil -replace SupabaseURL -string "${SUPABASE_URL:?}" "$config"
plutil -replace SupabaseAnonKey -string "${SUPABASE_PUBLISHABLE_KEY:?}" "$config"
