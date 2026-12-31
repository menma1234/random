#!/usr/bin/env python3

import html
import math
import re
import sys
import time

import requests


headers = """
REDACTED
"""

session = requests.Session()
for line in headers.split("\n"):
    if not line:
        continue
    
    if ':' not in line:
        url_format = line.split()[1].replace("/1/", "/{i}/")
        
        seq_match = re.search(r"(?<=_=)[\d]+", url_format)
        if not seq_match:
            sys.exit("couldn't find match for sequence number")
        seq = int(seq_match[0])
        seq_span = seq_match.span()
        url_format = url_format[:seq_span[0]] + "{seq}" + url_format[seq_span[1]:]
        
        time_match = re.search(r"(?<=t=)[\d]+", url_format)
        if not time_match:
            sys.exit("couldn't find match for time value")
        time_span = time_match.span()
        url_format = url_format[:time_span[0]] + "{time}" + url_format[time_span[1]:]
        
        continue
    
    key, value = line.split(": ", 1)
    session.headers[key] = value

url_format = "https://" + session.headers["Host"] + url_format
print("base url format:", url_format, file=sys.stderr)

for i in range(1, 3601):
    print(i, file=sys.stderr)
    
    r = session.get(url_format.format(i=i, seq=seq, time=math.floor(time.time() * 1000)))
    for entry in r.json()["list"]:
        name = html.unescape(entry["name"])
        if '"' in name:
            name = name.replace('"', '""')
        if '"' in name or "," in name:
            name = f'"{name}"'
        print(f"{entry['ranking']},{name},{entry['point']},{entry['id']},0")

    seq += 1
