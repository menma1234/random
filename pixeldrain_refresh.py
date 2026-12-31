#!/usr/bin/env python3

import os
import requests
import operator
import dateutil.parser
from datetime import datetime, timezone, timedelta

print(datetime.now())

error_log = '/root/downloads/__error.log'
try:
    os.remove(error_log)
except FileNotFoundError:
    pass

session = requests.Session()
session.auth = ('', 'REDACTED')

file_list_r = session.get('https://pixeldrain.com/api/user/files')
try:
    file_list_r.raise_for_status()
except Exception:
    with open('/root/downloads/__error.log', 'a') as error_file:
        error_file.write(f"{datetime.now()} Failed to get file list: {file_list_r.status_code} - {file_list_r.content}")

    raise

file_list = file_list_r.json()
now = datetime.now(timezone.utc)

for f in sorted(file_list['files'], key=operator.itemgetter('date_upload')):
    if f['mime_type'] == 'audio/x-m4a' and now - dateutil.parser.isoparse(f['date_last_view']) > timedelta(days=45):
        print(f'{datetime.now()} Downloading {f["name"]}')
        
        download_bytes = int(f['size'] * 0.11)
        
        downloaded = 0
        with session.get(f'https://pixeldrain.com/api/file/{f["id"]}', stream=True, headers={'Range': f'bytes=0-{download_bytes}'}) as r:
            if not r.ok:
                with open('/root/downloads/__error.log', 'a') as error_file:
                    error_file.write(f'{datetime.now()} Failed to download {f["name"]}: {r.status_code} - {r.content}')
                
                print(f'{datetime.now()} Error: {r.status_code} - {r.content}')
                continue
                
            for chunk in r.iter_content(chunk_size=2**20):
                downloaded += len(chunk)
        
        print(f'{datetime.now()} Downloaded {downloaded} bytes of {f["name"]}')
