import { accessHeaders as headers, accessSettings, cookieName, form, validSession } from "../lib/partner-access.js";

export default async function partnerAccess(request, context) {
  const cookies = request.headers.get("cookie") || "";
  const value = cookies.split(";").map((part) => part.trim()).find((part) => part.startsWith(`${cookieName}=`))?.slice(cookieName.length + 1);
  if (await validSession(value, accessSettings())) {
    const response = await context.next();
    response.headers.set("cache-control", "private, no-store");
    response.headers.set("x-robots-tag", "noindex, nofollow");
    return response;
  }
  if (request.method !== "GET" && request.method !== "HEAD") return new Response("Unauthorized", { status: 401, headers });
  return form();
}

export const config = { path: "/*", excludedPath: "/__partner-access" };
