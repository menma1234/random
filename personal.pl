#!/usr/bin/perl -CS

use strict;
use warnings;
use URI::Escape::XS;
use JSON::XS;
use Time::HiRes qw(time);
use HTML::Entities;
use Encode;
use Storable;
use DateTime;

my $file = 'last';
my $lastRun;

eval {
    $lastRun = retrieve($file);
};

if($@) {
    $lastRun = {};
    $lastRun->{'seq'} = 1516161724147;
    $lastRun->{'cookie'} = "PCpWMio-TFplTlBma0JIVUlGblVhOG9acHdvaUlTRlhJTjBiRzMzNUtMa1ZRV25WVGxvc3lsc25ReVJPanA3cmdlQWFxS0JwdnYyR1FVVEszVFRhNjhkS21DUmNYTmFIbElhSjA0WjJXSkZWb1FWeUlSZXNGa0RxTTdTcCtOUzhZeS9XaitFRG9UVGZOc243cTUzRm5QSnE4bEhsYzRsSXhITnRXRzg5Z2ZMSWtaRmxRaHI5ZGJkYXBITlIvdG9Fa1pEMkRTbmhZQ0c0L1UraExjRExrOVUvZTlCR0RQSDhBcW9tSkNjMFVtMTdHMnMzTzBPWUthV1FqV2hSMmd2UGc4UlhibWNMNXJ4ZCt3ZFk0NjlJNklDTEZzTS8xYTRxWGhvZSsrZjd0czBCRmsxNnAxUlozUFRuQmgrc0hZa1VTRm9nZjRwYVNDcHVpWWdBakNXVVdvR1dEYVZDL2Ewak5IVnpadDNZNWdPcXgvOUlZRGE2dXBCa0d6czdybzZwSFJZcmNTdzJYVUM3NzR4dzJaeDdMV0Rpa0dQMWd4bU5ld1cwVlRhY2NjR1lmcHI1anZTaCs2TWJablhrMlkrOHB2WDBCZGlaYnE5YUN2RnZiQ3hnZGVQaE51SngrZG1vRnVMV1NCMTdsbDVXNG43WElOekc1M0FHalJFYXdrY0lxZG1aeGFhUDRzdXk1Y1NwdVpzejdLcFdxb1BNZWJVU3FkekJTOE5tTXRBb0E2M09tZGhNMTh3aVJWbW9XSXFGZ3NDSmdhYUNEN3pVN0k0T1NQVTBOZktTaitzQT09QmRqbDRxOXFuYnNiS0tsc0R1Z3BndGVMcUVmR3VzYy1sam5GMmFMS1ViOA";
}

my $response = qx(curl -i 'http://gbf.game.mbga.jp/' -H 'Connection: keep-alive' -H 'Upgrade-Insecure-Requests: 1' -H 'User-Agent: Mozilla/5.0 (Linux; Android 6.0; Nexus 5 Build/MRA58N) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/68.0.3440.106 Mobile Safari/537.36' -H 'DNT: 1' -H 'Accept: text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,image/apng,*/*;q=0.8' -H 'Accept-Encoding: gzip, deflate' -H 'Accept-Language: en-US,en;q=0.9' -H 'Cookie: PRE=%2F%5Fpf%5Fsmart%5Fauth%3Ftimestamp%3D1534992259%26url%3Dhttp%253A%252F%252Fg12016007%2Esp%2Epf%2Embga%2Ejp%252F%26app%5Fid%3D12016007%26sign%3D854995939d83d429966024713ea78b55902854310d9e990fed1c2894195c2d7b; access_gbtk=3649f59639c294535cadc92ca4aebe695bcf976c; access_gbtk=3649f59639c294535cadc92ca4aebe695bcf976c; wing=bDthrOl%2B5jWSCgf%2FJ6ltt%2BoIJEkF%2FR5wjjpnTZl3IqdM1QTPlg04d4sjQFV3inGKSH94Rudj0N3uswsbLvnBmgxtU53w7ph12yaeShvcOa8%3D; t=8cec4a4895df6d341b5714cd1e154292a8106c2e; midship=$lastRun->{'cookie'}' --compressed 2>/dev/null);

$lastRun->{'cookie'} = $response =~ s/^.*midship=(.*?);.*$/$1/rs;

if($response !~ /^.*Game.version = "([\d]+)".*$/s) {
    $lastRun->{'seq'}++;
    store($lastRun, $file);
    exit 1;
}

$response =~ s/^.*Game.version = "([\d]+)".*$/$1/s;
$lastRun->{'version'} = $response;

my $time = int(time * 1000);
$response = qx(curl -i 'http://gbf.game.mbga.jp/teamraid040/ranking_user/content/index?_=$lastRun->{'seq'}&t=$time&uid=10596400' -H 'X-VERSION: $lastRun->{'version'}' -H 'DNT: 1' -H 'Accept-Encoding: gzip, deflate' -H 'Accept-Language: en-US,en;q=0.9' -H 'User-Agent: Mozilla/5.0 (Linux; Android 6.0; Nexus 5 Build/MRA58N) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/68.0.3440.106 Mobile Safari/537.36' -H 'Accept: application/json, text/javascript, */*; q=0.01' -H 'Referer: http://gbf.game.mbga.jp/' -H 'X-Requested-With: XMLHttpRequest' -H 'Cookie: PRE=%2F%5Fpf%5Fsmart%5Fauth%3Ftimestamp%3D1534992259%26url%3Dhttp%253A%252F%252Fg12016007%2Esp%2Epf%2Embga%2Ejp%252F%26app%5Fid%3D12016007%26sign%3D854995939d83d429966024713ea78b55902854310d9e990fed1c2894195c2d7b; access_gbtk=3649f59639c294535cadc92ca4aebe695bcf976c; access_gbtk=3649f59639c294535cadc92ca4aebe695bcf976c; wing=bDthrOl%2B5jWSCgf%2FJ6ltt%2BoIJEkF%2FR5wjjpnTZl3IqdM1QTPlg04d4sjQFV3inGKSH94Rudj0N3uswsbLvnBmgxtU53w7ph12yaeShvcOa8%3D; t=8cec4a4895df6d341b5714cd1e154292a8106c2e; midship=$lastRun->{'cookie'}' -H 'Connection: keep-alive' --compressed 2>/dev/null);

if($response =~ /^.*midship=(.*?);.*$/s) {
    $lastRun->{'cookie'} = $response =~ s/^.*midship=(.*?);.*$/$1/rs;
}

$response =~ s/^.*?[\s]{3,}//s;

my $ref = decode_json($response);

if($ref->{"redirect"}) {
    $lastRun->{'seq'}++;
    store($lastRun, $file);
    exit 1;
}

my $data = decodeURIComponent($ref->{"data"});

my @points = $data =~ /^.*>([\d,]+)<\/span><.*$/gm;

if(scalar @points == 8) {
    $points[4] =~ s/,//g;
    $points[5] =~ s/,//g;
    $points[6] =~ s/,//g;
    $points[7] =~ s/,//g;
    my $delta20k = $points[4] - $lastRun->{'personal20k'};
    my $delta30k = $points[5] - $lastRun->{'personal30k'};
    my $delta40k = $points[6] - $lastRun->{'personal40k'};
    my $delta80k = $points[7] - $lastRun->{'personal80k'};
    
    if($delta20k != 0) {
        if($delta20k < 0) {
            $delta20k = 0;
        }
        
        if($delta30k < 0) {
            $delta30k = 0;
        }
        
        if($delta40k < 0) {
            $delta40k = 0;
        }
        
        if($delta80k < 0) {
            $delta80k = 0;
        }
        
        if($delta20k == 0 && $delta30k == 0 && $delta40k == 0 && $delta80k == 0) {
            exit 0;
        }
        
        $lastRun->{'personal20k'} = $points[4];
        $lastRun->{'personal30k'} = $points[5];
        $lastRun->{'personal40k'} = $points[6];
        $lastRun->{'personal80k'} = $points[7];

        my $dt = DateTime->now(time_zone=>"Asia/Tokyo");
        print $dt->ymd . ' ' . ($dt->hour < 10 ? '0' : '') . $dt->hour . ':' . ($dt->minute < 10 ? '0' : '') . $dt->minute . "\t$points[4]\t$delta20k\t$points[5]\t$delta30k\t$points[6]\t$delta40k\t$points[7]\t$delta80k\n";
    }
}

$lastRun->{'seq'}++;
store($lastRun, $file)
