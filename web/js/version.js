// Dao Pack web app: the build version for cache-busting asset URLs.
// tools/build_web.sh loads every module as "x.js?v=<hash>"; this module reads that query
// back so the engine and content are fetched under the same version. Unbuilt, it is "".
export const VERSION = new URL(import.meta.url).search;

/** The path with the build version appended, so a new deploy never mixes with cached files. */
export function versioned(path) { return VERSION ? `${path}${VERSION}` : path; }
