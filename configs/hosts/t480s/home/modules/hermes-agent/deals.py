import base64
import functools
import html
import json
import os
import re
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

# Facebook answers 400 or an empty page unless the request looks like a browser navigation.
HEADERS = {
    "User-Agent": "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0 Safari/537.36",
    "Accept": "text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8",
    "Accept-Language": "en-US,en;q=0.9",
    "Sec-Fetch-Dest": "document",
    "Sec-Fetch-Mode": "navigate",
    "Sec-Fetch-Site": "none",
    "Sec-Fetch-User": "?1",
    "Upgrade-Insecure-Requests": "1",
}
# Local search areas. OfferUp reads its area from a cookie, else guesses from the IP.
# facebook is the Marketplace page ID; logged out, Facebook ignores the radius, and an unknown slug falls back to IP location.
# craigslist is the area slug; the lat/lon and radius pick the listings.
AREAS = [
    # 30 miles reaches Paso Robles and Santa Maria from SLO.
    {"name": "SLO", "city": "San Luis Obispo", "zip": "93401", "lat": 35.2828, "lon": -120.6596,
     "radius": 30, "facebook": "113468615330042", "craigslist": "slo"},
    # 20 miles from Northridge covers the SFV plus Santa Clarita, Simi Valley, Burbank and Glendale.
    # Facebook has no SFV page; this is its Los Angeles page.
    {"name": "SFV", "city": "Northridge", "zip": "91324", "lat": 34.2381, "lon": -118.5301,
     "radius": 20, "facebook": "110955175595189", "craigslist": "losangeles"},
]
# Broad terms; the agent filters out the noise they bring in.
QUERIES = ["gaming laptop", "desktop", "gaming pc", "pc parts", "computer parts", "zephyrus g14"]
CRAIGSLIST_CATEGORIES = ["sya", "syp"]  # computers, computer parts
EBAY_CATEGORY = "58058"  # Computers/Tablets & Networking
# Broad searches also return furniture, clothes and groceries; only titles matching this reach the agent.
COMPUTER = re.compile(
    r"laptop|notebook|chromebook|macbook|\bi?mac\b|computer|computadora|desktop|workstation|server|(?<!\d )(?<!\d-)\bpcs?\b"
    r"|gaming (set ?up|rig)|\b[gc]pu\b|processor|motherboard|\bram\b(?! ?\d500)|ddr\d|\bssd|nvme|\bhdd|\bsata\b|hard (drive|disk)"
    r"|power supply|\bpsu\b|graphics|geforce|nvidia|radeon|\b[rg]tx|\brx ?\d{3,4}|\d{4} ?(ti|xtx?|super|x3d)\b"
    r"|\bamd\b|ryzen|threadripper|intel\b|xeon|\bi[3579]\b"
    r"|\b(hp|dell|lenovo|asus|acer|msi|razer|alienware|gigabyte|asrock|evga|zotac|beelink|nuc)\b"
    r"|thinkpad|thinkcentre|optiplex|latitude|zephyrus|\brog\b|legion|omen\b|predator|surface (pro|laptop|book|go)",
    re.IGNORECASE)
ALERT_AFTER = 3  # failed checks in a row before a site counts as blocked; one-off timeouts are common
SEEN = Path.home() / ".hermes/deals-seen.json"
STATE = Path.home() / ".hermes/deals-state.json"  # failed checks per site, and the last lines sent to the agent
JOBS = Path.home() / ".hermes/cron/jobs.json"


def fetch(url, cookie=""):
    request = urllib.request.Request(url, headers={**HEADERS, "Cookie": cookie})
    return urllib.request.urlopen(request, timeout=30).read().decode()


def offerup(area, query):
    location = urllib.parse.quote(json.dumps({
        "city": area["city"], "state": "CA", "zipCode": area["zip"],
        "latitude": area["lat"], "longitude": area["lon"], "source": "manual",
    }))
    page = fetch("https://offerup.com/search?" + urllib.parse.urlencode({"q": query, "radius": area["radius"]}), "ou.location=" + location)
    data = json.loads(re.search(r'<script id="__NEXT_DATA__" type="application/json">(.*?)</script>', page, re.S).group(1))
    for tile in data["props"]["pageProps"]["searchFeedResponse"]["looseTiles"]:
        if listing := tile.get("listing"):
            yield ("https://offerup.com/item/detail/" + listing["listingId"],
                   listing["title"], "$" + str(listing["price"]), listing["locationName"])


def div_text(item, name):
    match = re.search(r'<div class="' + name + r'">\s*(.*?)\s*</div>', item, re.S)
    return html.unescape(match.group(1)) if match else "?"


def craigslist(area, category):
    params = urllib.parse.urlencode({"cat": category, "lat": area["lat"], "lon": area["lon"], "search_distance": area["radius"]})
    page = fetch(f"https://www.craigslist.org/search/area/{area['craigslist']}?" + params)
    for item in page.split('<li class="cl-static-search-result"')[1:]:
        yield (re.search(r'href="([^"]+)"', item).group(1),
               div_text(item, "title"), div_text(item, "price"), div_text(item, "location"))


def find_listings(node, found):
    if isinstance(node, dict):
        if "marketplace_listing_title" in node:
            found[node["id"]] = node
        else:
            for value in node.values():
                find_listings(value, found)
    elif isinstance(node, list):
        for value in node:
            find_listings(value, found)


def facebook(area, path):
    page = fetch(f"https://www.facebook.com/marketplace/{area['facebook']}/{path}")
    found = {}
    for blob in re.findall(r'<script type="application/json"[^>]*>(.*?)</script>', page, re.S):
        find_listings(json.loads(blob), found)
    for listing_id, listing in found.items():
        if not (listing.get("is_sold") or listing.get("is_pending")):
            place = (listing.get("location") or {}).get("reverse_geocode") or {}
            yield (f"https://www.facebook.com/marketplace/item/{listing_id}/",
                   listing["marketplace_listing_title"].replace("\n", " "),
                   listing["listing_price"]["formatted_amount"], place.get("city", "?"))


def slickdeals(_):
    feed = ET.fromstring(fetch("https://slickdeals.net/newsearch.php?mode=frontpage&searcharea=deals&searchin=first&rss=1"))
    for item in feed.iter("item"):
        # The price is in the title; the link's query string is only RSS tracking.
        yield item.findtext("link").split("?")[0], item.findtext("title"), "in title", "online"


# Disabled; uncomment this and its sources line to bring Reddit back.
# def reddit(_):
#     # Reddit's public API ends March 2027; arctic-shift is a free real-time archive, no key.
#     params = urllib.parse.urlencode({"subreddit": "hardwareswap", "limit": 100, "sort": "desc"})
#     page = fetch("https://arctic-shift.photon-reddit.com/api/posts/search?" + params)
#     for post in json.loads(page)["data"]:
#         price = re.search(r"\$\d[\d,.]*", post.get("selftext") or "")
#         # Titles tag their region like [USA-CA]; grab the state part before the closing bracket.
#         region = re.search(r"([A-Z]{2})\]", post["title"])
#         yield ("https://www.reddit.com" + post["permalink"], post["title"],
#                price.group(0) if price else "?", region.group(1) if region else "?")


@functools.cache
def ebay_token():
    # App token from the client credentials grant; EBAY_CLIENT_ID and EBAY_CLIENT_SECRET come from hermes_env.
    credentials = base64.b64encode(f"{os.environ['EBAY_CLIENT_ID']}:{os.environ['EBAY_CLIENT_SECRET']}".encode()).decode()
    body = urllib.parse.urlencode({"grant_type": "client_credentials", "scope": "https://api.ebay.com/oauth/api_scope"}).encode()
    request = urllib.request.Request("https://api.ebay.com/identity/v1/oauth2/token", body,
                                     {"Authorization": "Basic " + credentials, "Content-Type": "application/x-www-form-urlencoded"})
    return json.load(urllib.request.urlopen(request, timeout=30))["access_token"]


def ebay_api(path):
    request = urllib.request.Request("https://api.ebay.com/buy/browse/v1/" + path,
                                     headers={"Authorization": "Bearer " + ebay_token(), "X-EBAY-C-MARKETPLACE-ID": "EBAY_US"})
    return json.load(urllib.request.urlopen(request, timeout=30))


EBAY_ITEM_IDS = {}  # listing URL -> Browse API item ID, for fetching seller notes of new listings


def ebay(query):
    params = urllib.parse.urlencode({
        "q": query, "category_ids": EBAY_CATEGORY, "sort": "newlyListed", "limit": 50,
        "filter": "buyingOptions:{FIXED_PRICE},conditions:{USED},itemLocationCountry:US,deliveryCountry:US",
    })
    for item in ebay_api("item_summary/search?" + params).get("itemSummaries", []):
        shipping = ((item.get("shippingOptions") or [{}])[0].get("shippingCost") or {}).get("value", "?")
        # The link's query string is tracking; dropping it keeps the seen list stable.
        url = item["itemWebUrl"].split("?")[0]
        EBAY_ITEM_IDS[url] = item["itemId"]
        # eBay is the only source whose search results carry a condition grade.
        yield (url, f"{item['title']} ({item.get('condition', '?')})",
               f"${item['price']['value']} + ${shipping} shipping", "shipped")


def ebay_notes(item_id):
    # Sellers put defects (dead speakers, weak battery) in the description, which item pages load in an
    # iframe that web_extract never sees. shortDescription is skipped: it is often generic "zero defects" boilerplate.
    item = ebay_api("item/" + urllib.parse.quote(item_id))
    text = f"{item.get('conditionDescription', '')} {item.get('description', '')}"
    text = re.sub(r"<[^>]+>", " ", re.sub(r"(?is)<(script|style)\b.*?</\1>", " ", text))
    # shortcut: keeps the first 1000 characters, where sellers put the condition; raise it if notes get cut off.
    return " ".join(html.unescape(text).split())[:1000]


sources = []
for a in AREAS:
    sources += [("OfferUp", functools.partial(offerup, a), q) for q in QUERIES]
    sources += [("Facebook", functools.partial(facebook, a), "search?" + urllib.parse.urlencode({"query": q, "sortBy": "creation_time_descend"})) for q in QUERIES]
    # The computers category holds laptops, desktops and parts whatever their titles say.
    sources += [("Facebook", functools.partial(facebook, a), "computers?sortBy=creation_time_descend")]
    sources += [("Craigslist", functools.partial(craigslist, a), c) for c in CRAIGSLIST_CATEGORIES]
sources += [("Slickdeals", slickdeals, None)]
# sources += [("Reddit", reddit, None)]
sources += [("eBay", ebay, q) for q in QUERIES]


def collect(job):
    site, source, arg = job
    rows = []
    try:
        rows.extend(source(arg))
        # A blocked or changed page can still return 200, so an empty result counts as a failure.
        if not rows:
            raise ValueError("no listings on the page")
    except Exception as error:
        return site, rows, repr(error)
    return site, rows, None


def site_alerts(results, failing):
    """Return the updated failed-check counts per site, and an alert for each site that just reached ALERT_AFTER."""
    errors = {}
    for site, _, error in results:
        errors.setdefault(site, []).append(error)
    # At least half of a site's searches failing means the site is refusing us, not one slow request.
    down = {site: [e for e in found if e][-1] for site, found in errors.items() if 2 * sum(map(bool, found)) >= len(found)}
    # Every site at once is our own connection, not a block.
    if len(down) == len(errors):
        return failing, []
    failing = {site: failing.get(site, 0) + 1 for site in down}
    return failing, [
        f"SITE ALERT: {site} failed {ALERT_AFTER} checks in a row and may be rate limiting or blocking the deals bot. Last error: {down[site]}"
        for site, count in failing.items() if count == ALERT_AFTER]


def notes_or_unknown(url):
    try:
        return ebay_notes(EBAY_ITEM_IDS[url])
    except Exception:
        return "?"


def main():
    # All at once, so one slow source doesn't hold up the rest.
    with ThreadPoolExecutor(len(sources)) as pool:
        results = list(pool.map(collect, sources))
    listings = {url: rest for _, rows, _ in results for url, *rest in rows}

    seen = set(json.loads(SEEN.read_text())) if SEEN.exists() else set()
    new = {url: rest for url, rest in listings.items() if url not in seen and COMPUTER.search(rest[0])}
    new_ebay = [url for url in new if url in EBAY_ITEM_IDS]
    with ThreadPoolExecutor(16) as pool:
        notes = dict(zip(new_ebay, pool.map(notes_or_unknown, new_ebay)))

    state = json.loads(STATE.read_text()) if STATE.exists() else {"failing": {}, "sent": []}
    failing, alerts = site_alerts(results, state["failing"])
    lines = [f"{price} | {title} | {location} | {url}" + (f" | seller notes: {notes[url]}" if url in notes else "")
             for url, (title, price, location) in new.items()] + alerts
    # The last run's agent or Discord post failed (AI quota, usually), so nobody saw its lines: send them again.
    # Hermes updates last_status only when a run ends; a rebuild clears it.
    last_status = next(job.get("last_status") for job in json.loads(JOBS.read_text())["jobs"] if job["id"] == "local-deals")
    if last_status not in (None, "ok", "delivery_queued"):
        # shortcut: keeps the newest 200 lines so a long outage can't outgrow the prompt; raise it if deals get lost.
        lines = (state["sent"] + lines)[-200:]

    STATE.write_text(json.dumps({"failing": failing, "sent": lines}))
    SEEN.write_text(json.dumps(sorted(seen | listings.keys())))
    # Printing nothing makes Hermes skip the agent run.
    print("\n".join(lines))


if __name__ == "__main__":
    main()
