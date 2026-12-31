import { cookies, headers } from "next/headers";
import { previewUserAgent } from "@/lib/platform/dev-preview";
import { detectOS } from "@/lib/platform/in-app-browser";
import { IOS_APP_COOKIE } from "@/lib/platform/ios-app";
import { entrySheet } from "../../../_features/shell/entry";
import { OpenInApp } from "./open-in-app";
import { RedeemLink } from "./redeem-link";

export default async function SignInLinkPage({ params, searchParams }: PageProps<"/app/a/[code]">) {
  const [{ code }, { next, in: target }, jar, requestHeaders] = await Promise.all([params, searchParams, cookies(), headers()]);
  const sheet = entrySheet(next);
  const os = detectOS(previewUserAgent(requestHeaders) ?? requestHeaders.get("user-agent"));
  const hasApp = os === "ios" && (target === "app" || jar.has(IOS_APP_COOKIE));
  return hasApp ? <OpenInApp code={code} next={sheet} /> : <RedeemLink code={code} next={sheet} />;
}
