#!/usr/bin/perl -CS

use strict;
use warnings;
use URI::Escape::XS;
use JSON::XS;
use Time::HiRes qw(time);
use HTML::Entities;
use Encode;

my $seq = 1477707411068;

for(my $i = 1; $i <= 300; $i++) {
	print STDERR $i . "\n";
	
	my $time = int(time * 1000);
	my $response = qx(curl "http://game.granbluefantasy.jp/teamraid025/ranking_user/content/detail/$i?_=$seq&t=$time&uid=12102633" -H "X-VERSION: 1477636650" -H "DNT: 1" -H "Accept-Encoding: gzip, deflate, sdch" -H "Accept-Language: en-US,en;q=0.8" -H "User-Agent: Mozilla/5.0 (Windows NT 10.0; WOW64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/54.0.2840.71 Safari/537.36" -H "Accept: application/json, text/javascript, */*; q=0.01" -H "Cache-Control: max-age=0" -H "X-Requested-With: XMLHttpRequest" -H "Cookie: access_gbtk=6c83841bf5cbc40e132eaee805dd9d7682619d84; access_gbtk=6c83841bf5cbc40e132eaee805dd9d7682619d84; wing=SR7McdJBeh9RcBpNB1ZRjsTIvBD3mjef6arwixgfLiIc5N9Vz823glSUzYuZ6m4Z; dnalsi=F3AHqYh5OuLZOgb6; midship=PCpWMio-T0FNMVR4M1BmaWxCM2F6N2dFNEVnajdzMlpGR3FNVWxnK2tLbzhLbGtnVk9aU3BnTWRQYy9RWndGaUVyd1VpcHdjdVpDdFpDWWVFYTNPZlp2SWU3TlJEWUZES2JDcEFReDJsc1prZDVIU2RhalV0VG9kU3B3Nk1LeUJkK053QTBwckNGek9FT0MvZS9VSlZOUFliRVNZK3lVK0FkRy9DaWFPRTRKMUFRSE1DOGtXcU41eHpPUzhyYTI4dS9GMkQydGpmRElPUmFzaFFzRFlGOGROSzFjdCtWTDNFQ0VjV2JLTnlQaXJ6Z2FFNkxHUnFLQWZhWk0wU1c2T0VPRUxTQkF3VTFYMkJNRnkrWjFMNmk4cXRrQzc3cnJVZm5WOGl5RWJoQWZ1Z0NkMitMUUxlbEFuZFdBUGxvZytaU2JMSFljVG5UNDByU3ZOL2YzUHV5dFdRRitHRXY4NUlIbkFDT0REYU8xNnhtUXZhYi95Z3AzZHcwMWs0K2xDZ25oYmV3SVZvaCtqWVQ2Mkc1Tkc2eW9RNnBOdWYyam85NjVVazdqalBFd3pCaTg1Ymw1SmRndVk2cEZkdXJOMk5WdDJGTW5UdmR0YnIwVlFob3NGUitXZFlGZ0lUckJxUUdOZUg0SWZlbkRybXhpKzZoMjQyTTFjdVowelpYRWVxaE5mdUpHaC9oeTAxUGQ4R3Jra1lNbGhaSVVRPT1BSHdJRnliSVhzbGhIS3A4bzR4a01JSTR2aHdmaXQ0bW9CYkNsdTRTZGxV; t=eyJ0eXAiOiJKV1QiLCJhbGciOiJSUzI1NiJ9.eyJhdWQiOlsiNjY0MjEtMWIyYmMzNjEucHVibGljIiwiNjY0MjEtMWIyYmMzNjEuY29uZmlkZW50aWFsIl0sInN1YiI6IjcxMzQ5NDAxOSIsImF6cCI6IjY2NDIxLTFiMmJjMzYxLnB1YmxpYyIsInNjb3BlIjoiY29tbW9uX2FwaSBpZF90b2tlbiIsImlhdCI6MTQ3NzcwNzAzMywiZXhwIjoxNDc3NzEwNjMzfQ.J3CKWW5aW7dVhLN1EQVPpStNRjr25KUc3wg4hokt_H7DKliXYNacGcfjKYyojMs1jg-gsD74t6Sy0Rt40gFqySdFuY4ArLxtQHljj0vZ1f6tqp-mKNwU2afiMhxo4Z9b1HhdZSUXnUIfUYmzpTfzQiZcux3exEFbzU4ZcOK5hijo0tS8e7Fc-N1mPd8SKSJIvW3N4mu1-zlKdrnn5zKBsZDpvbWuqLLEmKaBwkwTquYLKxHoOGBgu-9kccRYKpIOchAegcbY9IxpW1Cqal6u3l72nCAMwIy5iQq589Se_FLsiMXoFLuj17bKChS0KDej-4K1ryDg2cQ9qPm1Psr7XA" -H "Connection: keep-alive" -H "Referer: http://game.granbluefantasy.jp/" --compressed 2>/dev/null);
	
	my $ref = decode_json($response);
	my $data = decodeURIComponent($ref->{"data"});

	my @lines = split /\n/, $data;
	foreach my $line(@lines) {
		if($line =~ /ico-rank/) {
			$line =~ s/^.*?([\d]+).*$/$1/g;
			print $line . "\t";
		} elsif($line =~ /txt-name/) {
			$line =~ s/^.*>(.+)<.*$/$1/g;
			$line = decode_utf8($line);
			decode_entities($line);
			print $line . "\t";
		} elsif($line =~ /txt-total-record/) {
			if($line =~ /体/) {
				$line =~ s/^.*>([\d]+)<.*$/$1/g;
				print $line . " kills\t";
			} else {
				$line =~ s/^.*>([\d]+)<.*$/$1/g;
				print $line . " points\t";
			}
		} elsif($line =~ /btn-ranking-profile/) {
			$line =~ s/^.*data-location-href="(.*?)".*$/$1/g;
			print "http://gbf.game.mbga.jp/#" . $line . "\n";
		}
	}
	
	$seq++;
}
