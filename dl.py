#!/usr/bin/python3

import os
import subprocess
import time
from datetime import datetime
from pytz import timezone

channels = [
    'mogra',
#    'anisphere',
#    'ato_on',
#    'anime_mogra',
#    'animetic_anthemic',
#    'animenia_tokyo',
#    'kakkoiianison',
#    'ctrladj',
#    'anime_night',
#    'animagic_dj',
#    'otakou_mogra',
#    'elixir_mogra',
#    'milk_ring_records',
#    'turn_on',
#    'tokyogeekstyle',
#    'u_freaks',
#    'superpandasystem',
#    'sei_clu',
#    'animeltup',
#    'voice_goudou',
#    'rizuani',
#    'zuyor',
#    'otagroove',
#    'djwildparty',
#    'orochi_dj',
#    'barguild8192',
#    'usagi_production',
#    'asobinotes',
#    'genelixoh',
#    'sif_acns',
#    'sagisaworks',
#    'vr_ize',
#    'senrihin_night',
#    'peiko_dj',
#    'tsukiyume_jp',
#    'suisyou_rainbow',
#    'ryoryomm',
]

jst = timezone('Asia/Tokyo')
start = datetime(2022, 11, 22, 18, 50, 0, tzinfo=jst)
end = datetime(2030, 9, 24, 7, 0, 0, tzinfo=jst)

curls = {}

if datetime.now(jst) < start:
    wait = int((start - datetime.now(jst)).total_seconds())
    print('Sleeping for {} seconds'.format(wait))
    time.sleep(wait)

while datetime.now(jst) < end:
    print(datetime.now(jst))
    for channel in channels:
        filename = f'{channel} {datetime.now(jst).strftime("%Y-%m-%d %H_%M_%S")}'
        retval = subprocess.call(['streamlink', '--twitch-disable-ads', '--twitch-proxy-playlist=https://as.luminous.dev,https://eu.luminous.dev', '-o', f'{filename}.ts', f'http://twitch.tv/{channel}', 'audio_only'])

        if retval == 0:
            retval = subprocess.call(['/root/ts2m4a.sh', f'{filename}.ts'])
            if retval == 0:
                os.remove(f'{filename}.ts')
            popen = subprocess.Popen(['curl', '-k', '-T', f'{filename}.m4a', '-u', ':REDACTED', 'https://pixeldrain.com/api/file/'])
            curls[filename] = popen

    for k in list(curls.keys()):
        if curls[k].poll() is not None:
            del curls[k]
    time.sleep(15)
