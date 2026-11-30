import type { BillingTask } from "@/lib/stashh/types";

/** Copy for the app's chrome: the profile button and sheet's name, Premium's, the credits note. */
export const shellCopy = {
  en: {
    profile: "Profile",
    premium: "Premium",
    /** The note that drops in when a task's credits come in, and what earned them. */
    earned: (n: number) => `You earned ${n} ${n === 1 ? "credit" : "credits"}`,
    earnedFor: { first_list: "For your first list", first_web_visit: "For opening your map on the web" } satisfies Record<BillingTask, string>,
  },
  tr: {
    profile: "Profil",
    premium: "Premium",
    earned: (n: number) => `${n} kredi kazandın`,
    earnedFor: { first_list: "İlk listen için", first_web_visit: "Haritanı web’de açtığın için" },
  },
};
