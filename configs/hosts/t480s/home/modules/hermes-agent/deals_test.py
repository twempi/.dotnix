# Run with: python3 deals_test.py
import json
import tempfile
from pathlib import Path

import deals

OK, BAD = ("eBay", [1], None), ("Facebook", [], "HTTP 429")

# One alert, on the third failed check in a row, and a success resets the count.
failing, sent = {}, []
for _ in range(5):
    failing, alerts = deals.site_alerts([OK, BAD], failing)
    sent.append(len(alerts))
assert sent == [0, 0, 1, 0, 0], sent
assert deals.site_alerts([OK, ("Facebook", [1], None)], failing) == ({}, [])
# One slow search out of three is not a block, and everything failing is our own connection.
assert deals.site_alerts([OK, BAD, ("Facebook", [1], None), ("Facebook", [1], None)], {}) == ({}, [])
assert deals.site_alerts([BAD, ("eBay", [], "timeout")], {"Facebook": 2}) == ({"Facebook": 2}, [])

for title in ["5070ti", "7800x3d", "Gaming PC", "HP Omen 16", "8gb laptop ram", "Full gaming set up", "12TB Exos SATA drives"]:
    assert deals.COMPUTER.search(title), title
for title in ["5 piece dining set", "800 Pcs Twist Ties", "2019 Ram 1500", "Tomato Soup", "Gaming Desk"]:
    assert not deals.COMPUTER.search(title), title

# Lines from a failed run are sent again; lines from a good run are not.
with tempfile.TemporaryDirectory() as tmp:
    deals.SEEN, deals.STATE, deals.JOBS = (Path(tmp) / name for name in ("seen", "state", "jobs"))
    printed = []
    deals.print = printed.append

    def run(last_status, *titles):
        deals.JOBS.write_text(json.dumps({"jobs": [{"id": "local-deals", "last_status": last_status}]}))
        deals.sources = [("eBay", lambda _: [(title, title, "$1", "here") for title in titles], None)]
        deals.main()
        return printed.pop()

    assert run(None, "laptop A", "soup") == "$1 | laptop A | here | laptop A"
    assert run("error", "laptop A", "laptop B").count("laptop A |") == 1
    assert "laptop A" in run("error", "laptop B")
    assert run("ok", "laptop A", "laptop B") == ""
print("ok")
