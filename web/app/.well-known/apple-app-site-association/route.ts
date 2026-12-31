/**
 * Lets iOS open a DM sign-in link in the Stashh app when it is installed. Only those links: every
 * other page stays on the web. Apple's CDN reads this without following redirects, as JSON.
 */
export const dynamic = "force-static";

const APP_ID = "MF6BPKJTF8.io.littlebigapps.stashh";

export function GET() {
  return Response.json({
    applinks: { details: [{ appIDs: [APP_ID], components: [{ "/": "/app/a/*", comment: "Personal sign-in links" }] }] },
  });
}
