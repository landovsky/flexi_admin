export function CSRFToken() {
  const metaTag = document.querySelector('meta[name="csrf-token"]');
  return metaTag ? metaTag.getAttribute("content") : null;
}

// The list params a reload or a shared link needs to show the same rows (sort, order, page, size).
export const LIST_STATE_PARAMS = ["fa_sort", "fa_order", "fa_page", "fa_per_page"];

// Sorting, paging and the page-size select fetch the list as a turbo stream, so the address bar
// would keep the unsorted first page. A host that sets config.list_url_state gets the list's
// state written into the browser URL as well ("advance": a history entry per click; "replace":
// the current one rewritten). The value comes from the list frame's data-fa-url-state attribute.
export function fetchTurboContent(event, path) {
  event.preventDefault();
  const urlState = listUrlStateFor(event.currentTarget);

  fetch(path, {
    headers: {
      Accept: "text/vnd.turbo-stream.html",
    },
  })
    .then((response) => response.text().then((html) => ({ ok: response.ok, html })))
    .then(({ ok, html }) => {
      Turbo.renderStreamMessage(html);
      if (ok && urlState) recordListState(path, urlState);
    })
    .catch((error) => {
      console.error("Error fetching content:", error);
    });
}

export function listUrlStateFor(element) {
  const holder = element?.closest?.("[data-fa-url-state]");
  const mode = holder?.dataset.faUrlState;
  return mode === "advance" || mode === "replace" ? mode : null;
}

// The browser URL to show after fetching `requestPath`, or null when it should stay as it is.
// Only the page's own list writes the URL: a list embedded in a detail page fetches another
// controller's index, and the detail page would ignore fa_sort on reload anyway. Filters (q, etc.)
// already live in the page URL, so only the list-state params are taken from the request.
export function listStateUrl(requestPath, currentHref) {
  const current = new URL(currentHref);
  const request = new URL(requestPath, current);
  if (request.pathname !== current.pathname) return null;

  const next = new URL(current);
  LIST_STATE_PARAMS.forEach((key) => {
    const value = request.searchParams.get(key);
    if (value) next.searchParams.set(key, value);
    else next.searchParams.delete(key);
  });
  // the third click on a header goes back to the list's own order: nothing to remember
  if (next.searchParams.get("fa_order") === "default") {
    next.searchParams.delete("fa_sort");
    next.searchParams.delete("fa_order");
  }
  if (next.searchParams.get("fa_page") === "1") next.searchParams.delete("fa_page");

  return next.href === current.href ? null : next;
}

// Write the URL through Turbo's own history so Back / Forward run a Turbo restoration visit
// (the server renders that URL's sort and page). Also move Turbo's idea of the rendered location,
// or the snapshot Turbo caches on leaving the page would be filed under the old, unsorted URL.
export function recordListState(requestPath, mode) {
  const url = listStateUrl(requestPath, window.location.href);
  if (!url) return;

  const session = window.Turbo?.session;
  const turboHistory = session?.history;
  if (turboHistory?.push && turboHistory?.replace) {
    mode === "replace" ? turboHistory.replace(url) : turboHistory.push(url);
    if (session.view) session.view.lastRenderedLocation = url;
  } else if (mode === "replace") {
    history.replaceState(history.state, "", url.href);
  } else {
    history.pushState(history.state, "", url.href);
  }
}

export function markValid(event) {
  event.target.setCustomValidity("");
  event.target.checkValidity();
}
