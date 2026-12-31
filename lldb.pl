#!/usr/bin/perl

use CGI qw(-utf8);
use strict;
use warnings;
use experimental 'smartmatch';
use HTML::Entities;
use Time::Local qw(timegm);
use Cwd;
use DBI;
use POSIX qw(strftime);
use Switch;
use Encode;
use JSON;
use Path::Tiny qw(path);

sub trim {
    my $s = shift;
    $s =~ s/^\s+|\s+$//g;
    return $s;
}

my $sideStoryQuery = "SELECT unit_number, character_name, title, voice_content FROM subscenario_m S, subscenario_setting_m SS, asset_voice_m A, unit_m U where SS.asset_voice_id = A.asset_voice_id and S.subscenario_id = SS.subscenario_id and S.unit_id = U.unit_id and unit_number in (<number>) order by unit_number";
my $quoteQuery = "SELECT unit_number, U.name, voice_content FROM unit_random_voice_m URV, unit_m U, asset_voice_m A where URV.unit_id = U.unit_id and URV.asset_voice_id = A.asset_voice_id and unit_number in (<number>)";
my $specialQuoteQuery = "SELECT U.name, voice_content FROM unit_period_voice_m UPV, unit_type_m U, asset_voice_m A where UPV.unit_type_id = U.unit_type_id and UPV.asset_voice_id = A.asset_voice_id and month_from = <month> and day_from = <day>";
my $rallyEventQuery = "select distinct eqm.chapter, eqp.name as location, es.title, eqm.description as summary, lt.name as song from event_quest_pin_m eqp, event_quest_main_m eqm, event_scenario_m es left join event_quest_free_live_m eqfl on eqfl.event_quest_pin_id = eqp.event_quest_pin_id left join event_quest_live_m eql on eqfl.live_difficulty_id = eql.live_difficulty_id left join live_setting_m ls on eql.live_setting_id = ls.live_setting_id left join live_track_m lt on ls.live_track_id = lt.live_track_id where eqm.event_quest_pin_id = eqp.event_quest_pin_id and eqm.event_scenario_id = es.event_scenario_id and eqp.event_id = (select max(event_id) from event_quest_pin_m)";

my $maxUnitNumber = "select max(unit_number) num from unit_m";
my $cardGenQuery = "SELECT unit_number, eponym, UT.name, normal_icon_asset, U.rarity, attribute_id, unit_level, hp_max - hp_diff as hp, smile_max - smile_diff as smile, pure_max - pure_diff as pure, cool_max - cool_diff as cool, US.name as skill, USL.description, skill_effect_type, trigger_type, USL.unit_skill_id, USL.effect_value, USL.discharge_time, trigger_value, activation_rate, ULS.name as center_skill, ULS.leader_skill_effect_type, ULS.effect_value as main_center_value, ULSE.effect_value as extra_center_value, ULSE.member_tag_id, disable_rank_up, school FROM unit_m U left join unit_skill_m US on default_unit_skill_id = US.unit_skill_id left join unit_skill_level_m USL on US.unit_skill_id = USL.unit_skill_id left join unit_leader_skill_m ULS on default_leader_skill_id = ULS.unit_leader_skill_id left join unit_leader_skill_extra_m ULSE on ULS.unit_leader_skill_id = ULSE.unit_leader_skill_id, unit_level_up_pattern_m UL, unit_type_m UT where U.unit_level_up_pattern_id = UL.unit_level_up_pattern_id and (skill_level = 1 or US.name is null) and unit_level in (1, (select max(unit_level) - 20 from unit_level_up_pattern_m where unit_level_up_pattern_id = U.unit_level_up_pattern_id), (select max(unit_level) from unit_level_up_pattern_m where unit_level_up_pattern_id = U.unit_level_up_pattern_id)) and U.unit_type_id = UT.unit_type_id and unit_number >= ? and unit_number <= ? order by unit_number";
my $cardGenQuery2 = "SELECT unit_number, eponym, UT.name, normal_icon_asset, U.rarity, attribute_id, unit_level, hp_max - hp_diff as hp, smile_max - smile_diff as smile, pure_max - pure_diff as pure, cool_max - cool_diff as cool, US.name as skill, USL.description, skill_effect_type, trigger_type, USL.unit_skill_id, USL.effect_value, USL.discharge_time, trigger_value, activation_rate, ULS.name as center_skill, ULS.leader_skill_effect_type, ULS.effect_value as main_center_value, ULSE.effect_value as extra_center_value, ULSE.member_tag_id, disable_rank_up FROM unit_m U left join unit_skill_m US on default_unit_skill_id = US.unit_skill_id left join unit_skill_level_m USL on US.unit_skill_id = USL.unit_skill_id left join unit_leader_skill_m ULS on default_leader_skill_id = ULS.unit_leader_skill_id left join unit_leader_skill_extra_m ULSE on ULS.unit_leader_skill_id = ULSE.unit_leader_skill_id, unit_level_up_pattern_m UL, unit_type_m UT where U.unit_level_up_pattern_id = UL.unit_level_up_pattern_id and (skill_level = 1 or US.name is null) and unit_level in (1, (select max(unit_level) - 20 from unit_level_up_pattern_m where unit_level_up_pattern_id = U.unit_level_up_pattern_id), (select max(unit_level) from unit_level_up_pattern_m where unit_level_up_pattern_id = U.unit_level_up_pattern_id)) and U.unit_type_id = UT.unit_type_id and UT.name = ? order by unit_number";
my $pairQuery = "select u2.name, u2.unit_number from unit_pair_m up1, unit_pair_m up2, unit_m u1, unit_m U2, unit_type_m UT where up1.unit_id = u1.unit_id and up1.pair = up2.pair and up1.unit_id != up2.unit_id and up2.unit_id = u2.unit_id and U2.unit_type_id = UT.unit_type_id and u1.unit_number = ? limit 1";
my $skillTargetQuery = "select effect_target from unit_skill_effect_target_m where unit_skill_id = ? order by effect_target desc";
my $triggerTargetQuery = "select trigger_target from unit_skill_trigger_target_m where unit_skill_id = ? order by trigger_target desc";

my $listSongsQuery = "select name from live_track_m";
my $songDetailsQuery = "select difficulty, stage_level, attribute_icon_id, c_rank_score, b_rank_score, a_rank_score, s_rank_score, c_rank_combo, b_rank_combo, a_rank_combo, s_rank_combo from live_setting_m s, live_track_m t where name = ? and s.live_track_id = t.live_track_id";

my $assignmentQuery = "select achievement_id, title, stage_level, params1 from achievement_m where start_date = (select max(start_date) from achievement_m where achievement_id < 3001001 or achievement_id > 4000000)";
#my $assignmentQuery = "select achievement_id, title, stage_level, params1 from achievement_m where start_date = (select max(start_date) from (select start_date from achievement_m where start_date < (select max(start_date) from achievement_m)))";
my $prevAssignmentQuery = "select title from achievement_m where achievement_id = ? - 1";

my %names = (
    '高坂穂乃果', 'Kousaka Honoka',
    '絢瀬絵里', 'Ayase Eli',
    '南ことり', 'Minami Kotori',
    '園田海未', 'Sonoda Umi',
    '星空凛', 'Hoshizora Rin',
    '西木野真姫', 'Nishikino Maki',
    '東條希', 'Toujou Nozomi',
    '小泉花陽', 'Koizumi Hanayo',
    '矢澤にこ', 'Yazawa Nico',
    '桜坂しずく', 'Ousaka Shizuku',
    '宮下ココ', 'Miyashita Coco',
    '逢沢遊宇', 'Aizawa Yuu',
    '一之瀬マリカ', 'Ichinose Marika',
    '結城紗菜', 'Yuuki Sana',
    '西村文絵', 'Nishimura Fumie',
    '永山みなみ', 'Nagayama Minami',
    'クリスティーナ', 'Christina',
    '菊池朱美', 'Kikuchi Akemi',
    '須田いるか', 'Suda Iruka',
    '杉崎亜矢', 'Sugisaki Aya',
    '御堂優理', 'Midou Yuuri',
    '佐伯麗音', 'Saeki Reine',
    '鳥居歩美', 'Torii Ayumi',
    '神谷理華', 'Kamiya Rika',
    '森嶋ななか', 'Morishima Nanaka',
    '九条聖来', 'Kujou Seira',
    '近江彼方', 'Konoe Kanata',
    '近江遥', 'Konoe Haruka',
    '下園咲', 'Shimozono Saki',
    '田中さち子', 'Tanaka Sachiko',
    '支倉かさね', 'Hasekura Kasane',
    '多々良るう', 'Tatara Ruu',
    '篠宮あきる', 'Shinomiya Akiru',
    '吉川瑞希', 'Kikkawa Mizuki',
    '白木凪', 'Shiraki Nagi',
    '藤城悠弓', 'Fujishiro Yumi',
    '深山聡子', 'Miyama Satoko',
    '山内奈々子', 'Yamauchi Nanako',
    '笹原京子', 'Sasahara Kyouko',
    '黒崎隼', 'Kurosaki Shun',
    '設楽ふみ', 'Shitara Fumi',
    '桐原優香', 'Kirihara Yuuka',
    '門田剣', 'Kadota Tsurugi',
    '斉木風', 'Saiki Fuu',
    'アルパカ', 'Alpaca',
    '福原命', 'Fukuhara Mikoto',
    '坂巻千鶴子', 'Sakamaki Chizuko',
    '志賀仁美', 'Shiga Hitomi',
    '鬼崎アキラ', 'Kizaki Akira',
    '紫藤美咲', 'Shidou Misaki',
    '月島結架', 'Tsukishima Yuuka',
    '兵藤さゆり', 'Hyoudou Sayuri',
    '蘭花', 'Ranpha',
    '黒羽咲夜', 'Kurobane Sakuya',
    'ラクシャータ', 'Rakshata',
    'レベッカ', 'Rebecca',
    '綾小路姫乃', 'Ayanokouji Himeno',
    '黒羽咲良', 'Kurobane Sakura',
    '白瀬小雪', 'Shirase Koyuki',
    '高天原睦月', 'Takamagahara Mutsuki',
    '相川涼', 'Aikawa Ryou',
    'イザベラ', 'Isabella',
    'エマ・ヴェルデ', 'Emma Verde',
    'ジェニファー', 'Jennifer',
    'マリア', 'Maria',
    'レオ', 'Leo',
    '早乙女紫', 'Saotome Yukari',
    '矢澤ここあ', 'Yazawa Cocoa',
    '矢澤虎太郎', 'Yazawa Cotarou',
    '矢澤こころ', 'Yazawa Cocoro',
    'ミカ', 'Mika',
    'フミコ', 'Fumiko',
    'ヒデコ', 'Hideko',
    '山田博子', 'Yamada Hiroko',
    'にこの母', 'Nico\'s Mother',
    'ことりの母', 'Kotori\'s Mother',
    '真姫の母', 'Maki\'s Mother',
    '穂乃果の母', 'Honoka\'s Mother',
    '高海千歌', 'Takami Chika',
    '桜内梨子', 'Sakurauchi Riko',
    '松浦果南', 'Matsuura Kanan',
    '黒澤ダイヤ', 'Kurosawa Dia',
    '渡辺曜', 'Watanabe You',
    '津島善子', 'Tsushima Yoshiko',
    '国木田花丸', 'Kunikida Hanamaru',
    '小原鞠莉', 'Ohara Mari',
    '黒澤ルビィ', 'Kurosawa Ruby',
    '上原歩夢', 'Uehara Ayumu',
    '中須かすみ', 'Nakasu Kasumi',
    '朝香果林', 'Asaka Karin',
    '宮下愛', 'Miyashita Ai',
    '優木せつ菜', 'Yuuki Setsuna',
    '天王寺璃奈', 'Tennouji Rina'
);

my %skills = (
    'タイマーチャーム', 'Timer Charm',
    'トータルチャーム', 'Total Charm',
    'リズミカルチャーム', 'Rhythmical Charm',
    'パーフェクトチャーム', 'Perfect Charm',
    'タイマーエール', 'Timer Yell',
    'トータルエール', 'Total Yell',
    'リズミカルエール', 'Rhythmical Yell',
    'パーフェクトエール', 'Perfect Yell',
    'トータルトリック', 'Total Trick',
    'タイマートリック', 'Timer Trick'
);

my %center = (
    'スマイルパワー', 'Smile Power',
    'スマイルハート', 'Smile Heart',
    'スマイルプリンセス', 'Smile Princess',
    'ピュアパワー', 'Pure Power',
    'ピュアハート', 'Pure Heart',
    'ピュアエンジェル', 'Pure Angel',
    'クールパワー', 'Cool Power',
    'クールハート', 'Cool Heart',
    'クールエンプレス', 'Cool Empress',
    'スマイルエンジェル', 'Smile Angel',
    'スマイルエンプレス', 'Smile Empress',
    'ピュアプリンセス', 'Pure Princess',
    'ピュアエンプレス', 'Pure Empress',
    'クールプリンセス', 'Cool Princess',
    'クールエンジェル', 'Cool Angel',
    'スマイルスター', 'Smile Star',
    'ピュアスター', 'Pure Star',
    'クールスター', 'Cool Star'
);

my %groups = (
    "1", "first years",
    "2", "second years",
    "3", "third years",
    "4", "&amp;micro;'s members",
    "5", "Aqours members",
    "6", "Printemps members",
    "7", "lily white members",
    "8", "BiBi members",
    "9", "CYaRon! members",
    "10", "AZALEA members",
    "11", "Guilty Kiss members"
);

my $q = CGI->new();
print $q->header("text/html;charset=UTF-8");
print '<!doctype html>';
print '<html>';

print '<head>';
print '<style type="text/css">';
print 'table { border-collapse: collapse; }';
print 'table, th, td { border: 1px solid black; padding: 3px; }';
print '</style>';
print '<title>LLDB</title></head><body>';

print '<div style = "float:left;"><p><strong>Enter SQL queries here (separate multiple with a semicolon):</strong></p>';
print '<form action = "lldb.pl" method = "post">';
print '<textarea rows = "18" cols = "100" name = "queries">' . ($q->param('queries') ? $q->param('queries') : "--" . $sideStoryQuery . ";\n\n--" . $quoteQuery . ";\n\n--" . $specialQuoteQuery . ";\n\n--" . $rallyEventQuery . ";") . '</textarea><br />';
print '<input type = "submit" value = "Submit" />';
print '</form></div>';

print '<div style = "float:left;margin-left:50px;"><p><strong>Upload new DB by URL:</strong></p>';
print '<form action = "lldb.pl" method = "post">';
print '<input type = "text" name = "url" />';
print '<input type = "submit" value = "Upload" />';
print '</form>';

print '<form action = "lldb.pl" method = "post">';
print '<input type = "text" name = "key" size = "2" />';
print '<input type = "text" name = "value" />';
print '<input type = "submit" value = "Update" />';
print '</form>';

print '<p><strong>Generate cards:</strong></p>';
print '<form action = "lldb.pl" method = "post">';
print 'From <input type = "text" name = "genFrom" size = "3" />';
print ' to <input type = "text" name = "genTo" size = "3" />';
print '<input type = "submit" value = "Generate" /><br />';
print 'Version: <input type = "text" name = "genVer" /><br />';
print '<label><input type = "radio" name = "added" value = "event" />Add event name: </label>';
print '<input type = "text" name = "eventName" /><br />';
print '<label><input type = "radio" name = "added" value = "today" />Add today\'s date</label><br />';

print '<select name = "name">';

foreach my $key (sort(keys %names)) {
    print '<option value = "' . $key . '"';
    if($q->param('name') && encode_utf8($q->param('name')) eq $key) {
        print ' selected';
    }
    print '>' . $key . '</option>';
}

print '</select>';

print '</form>';

print '<p><strong>Generate songs:</strong></p>';
print '<form action = "lldb.pl" method = "post">';
print '<select name = "songName">';

my $dbh = DBI->connect("dbi:SQLite:dbname=../stuff/jp_all.db_", "", "", {
    PrintError => 0,
    RaiseError => 1,
    AutoCommit => 1,
    FetchHashKeyName => 'NAME_lc',
    });

my $sth = $dbh->prepare($listSongsQuery);
$sth->execute();

while (my $row = $sth->fetch) {
    print '<option value = "' . ${$row}[0] . '"';
    if($q->param('songName') && encode_utf8($q->param('songName')) eq ${$row}[0]) {
        print ' selected';
    }
    print '>' . ${$row}[0] . '</option>';
}

$dbh->disconnect;

print '</select>';
print '<input type = "submit" value = "Generate" /><br />';
print '<label><input type = "checkbox" name = "event" /> Event Song</label>';
print '</form>';

print '<form action = "lldb.pl" method = "post">';
print '<p><input type = "submit" name = "assignments" value = "Generate latest assignments" /></p>';
print '</form></div><br style = "clear:both;" />';

if($q->param('url')) {
    my $cmd;
    my $url = $q->param('url');
    
    if($url =~ /\.db_$/) {
        $cmd = "wget -O ../stuff/jp_all.db_ " . $q->param('url') . " > /dev/null 2>&1";
    } elsif($url =~ /\.tar\.gz$/) {
        $cmd = "wget -O ../stuff/dbs.tar.gz " . $q->param('url') . " > /dev/null 2>&1";
    }
    qx($cmd);
    
    if($url =~ /\.tar\.gz$/) {
        my $orig_cwd = cwd;
        chdir "../stuff";
        
        qx(tar -xzf dbs.tar.gz);
        my $dir = qx(tar -tzf dbs.tar.gz | sed -n 1p);
        $dir =~ s/\n//;
        chdir $dir;
        qx(find . -name *.db_ -exec sqlite3 {} .dump ';' >dump.sql);
        qx(cp ../asdf.sh .);
        qx(./asdf.sh);
        chdir "..";
        qx(sqlite3 jp_all.db_ <$dir/dump.sql > /dev/null 2>&1);
        #qx(./decall.py jp_all.db_ db/__keybag.json);
        #qx(cp -f db/__keybag.json __keybag.json);
        
        qx(rm -fr $dir);
        qx(rm -f dbs.tar.gz);
        
        chdir $orig_cwd;
    }
    
    #my $dbh = DBI->connect("dbi:SQLite:dbname=../stuff/jp_all.db_", "", "", {
    #    PrintError => 0,
    #    RaiseError => 1,
    #    AutoCommit => 1,
    #    FetchHashKeyName => 'NAME_lc',
    #    });
    #
    #my @tables = ("unit_m", "live_track_m", "unit_skill_m", "unit_skill_level_m", "unit_leader_skill_m", "asset_voice_m", "subscenario_m", "subscenario_setting_m", "unit_removable_skill_m");
    #
    #foreach my $table (@tables) {
    #    my $sth = $dbh->prepare("select * from " . $table . " where release_tag not null");
    #    $sth->execute();
    #    
    #    while (my $row = $sth->fetchrow_hashref) {
    #        my $enc = $row->{'release_tag'};
    #        my $cmd = "./dec.py $row->{'_encryption_release_id'} $enc";
    #        my $json = qx($cmd);
    #        $json =~ s/'/"/g;
    #        $json =~ s/False/false/g;
    #        my $obj = decode_json($json);
    #        
    #        my $updates = "";
    #        foreach my $key (keys %{ $obj }) {
    #            if(length $updates > 0) {
    #                $updates .= ", ";
    #            }
    #            
    #            $updates .= $key . " = " . (ref($obj->{$key}) eq "JSON::PP::Boolean" && $obj->{$key} == JSON::false ? "null" : ("'" . $obj->{$key} . "'"));
    #        }
    #        my $sth2 = $dbh->prepare("update " . $table . " set " . $updates . " where release_tag = '" . $enc . "'");
    #        $sth2->execute();
    #    }
    
    #}
    #
    #$dbh->disconnect();
    
    $cmd = "cp ../stuff/jp_all.db_ ../stuff/jp_all.db_." . timegm(gmtime);
    qx($cmd);
    
    print "<p>Uploaded.</p>";
} elsif($q->param('key')) {
    my $orig_cwd = cwd;
    chdir "../stuff";
    
    my $text = path("__keybag.json")->slurp_utf8;
    my $keys = decode_json($text);

    my $val = {};
    $val->{'key'} = $q->param('value');
    $keys->{$q->param('key')} = $val;

    $text = JSON->new->utf8->space_after->encode($keys);
    path("__keybag.json")->spew_utf8($text);
    
    qx(./decall.py jp_all.db_ __keybag.json);
    
    chdir $orig_cwd;
    
    my $cmd = "cp ../stuff/jp_all.db_ ../stuff/jp_all.db_." . timegm(gmtime);
    qx($cmd);
} elsif($q->param('queries')) {
    my @queryList = split(/;/, $q->param('queries'));

    foreach(@queryList) {
        $_ = trim($_);
        print '<h3>Query: ' . encode_entities($_) . '</h3>';
        $_ =~ s/'/'\\''/g;
        
        my $cmd = "echo '" . $_ . ";' | sqlite3 -header -html ../stuff/jp_all.db_ 2>&1";
        my $output = qx($cmd);
        
        if(index($output, "<TR>") >= 0) {
            print '<table>' . $output . "</table>";
        } else {
            print "<p>" . $output . "</p>";
        }
    }
} elsif($q->param('genFrom') || $q->param('name')) {
    my $cardlist = '';
    
    print "<p>Generated cards:</p>";
    print '<textarea rows = "20" cols = "150">';
    
    my $dbh = DBI->connect("dbi:SQLite:dbname=../stuff/jp_all.db_", "", "", {
        PrintError => 0,
        RaiseError => 1,
        AutoCommit => 1,
        FetchHashKeyName => 'NAME_lc',
        });
    
    my $sth;
    
    if($q->param('genFrom')) {
        my $to = $q->param('genTo');
        if(!($to)) {
            my $sth = $dbh->prepare($maxUnitNumber);
            $sth->execute();
            $to = ($sth->fetchrow_array)[0];
        }
        
        $sth = $dbh->prepare($cardGenQuery);
        $sth->execute($q->param('genFrom'), $to);
    } else {
        $sth = $dbh->prepare($cardGenQuery2);
        $sth->execute($q->param('name'));
    }
    
    while (my $lv1 = $sth->fetchrow_hashref) {
        my ($lvsoft, $lvmax);
        my ($name, $appeal, $centerskill);
        
        if($lv1->{'disable_rank_up'} != 0) {
            $lvmax = $lv1;
        } else {
            $lvsoft = $sth->fetchrow_hashref;
            $lvmax = $sth->fetchrow_hashref;
        }
        
        if(exists($names{$lvmax->{'name'}})) {
            $name = $names{$lvmax->{'name'}};
        } else {
            $name = $lvmax->{'name'};
        }
        my $promo = $lvmax->{'normal_icon_asset'} =~ /rankup/;
        
        print "{{ MemberCardTable\n";
        
        print "| MemberID = $lvmax->{'unit_number'}\n";
        
        print '| AttrColor = ';
        if($lvmax->{'attribute_id'} == 1) { print 'red'; }
        elsif ($lvmax->{'attribute_id'} == 2) { print 'green'; }
        elsif ($lvmax->{'attribute_id'} == 3) { print 'blue'; }
        else { print 'purple'; }
        print "\n";
        
        print "| MemberName = $name\n";
        
        print '| Rarity = ';
        if($lvmax->{'rarity'} == 1) { print 'Normal'; }
        else {
            if($lvmax->{'rarity'} == 3) { print 'Super '; }
            elsif($lvmax->{'rarity'} == 4) { print 'Ultra '; }
            elsif($lvmax->{'rarity'} == 5) { print 'Super Super '; }
            print 'Rare';
        }
        print "\n";
        
        if($lvmax->{'eponym'} && !$promo) {
            print '| Version = ';
            if($q->param('genVer')) { print $q->param('genVer'); }
            print " Ver.\n";
        }
        
        my $filename = '';
        my @nameArray = split(/ /, $name);
        $filename .= $nameArray[$#nameArray];
        
        if($lv1->{'disable_rank_up'} == 0) {
            if($lvmax->{'attribute_id'} == 1) { $filename .= ' smile'; }
            elsif ($lvmax->{'attribute_id'} == 2) { $filename .= ' pure'; }
            elsif ($lvmax->{'attribute_id'} == 3) { $filename .= ' cool'; }
        }
        $filename .= ' ';
        if($lvmax->{'rarity'} == 1) { $filename .= "n"; }
        elsif($lvmax->{'rarity'} == 2) { $filename .= "r"; }
        elsif($lvmax->{'rarity'} == 3) { $filename .= "sr"; }
        elsif($lvmax->{'rarity'} == 4) { $filename .= "ur"; }
        elsif($lvmax->{'rarity'} == 5) { $filename .= "ssr"; }
        $filename .= $lvmax->{'unit_number'};
        
        if($lv1->{'disable_rank_up'} == 0) {
            print '| Filename = ';
            if($promo) {
                print 'promo';
            } else {
                print "$filename.jpg";
            }
            print "\n";
            
            print "| Filename_t = $filename t.jpg\n";
        } else {
            print "| Filename_t = $filename.jpg\n";
        }
        
        print "| MaxLV = $lvmax->{'unit_level'}\n";
        
        print "| HP = $lvmax->{'hp'}\n";
        
        print "| Smile = $lvmax->{'smile'}\n";
        
        print "| Pure = $lvmax->{'pure'}\n";
        
        print "| Cool = $lvmax->{'cool'}\n";
        
        if($lvmax->{'skill'}) {
            print '| AppealName = ';
            if(exists($skills{$lvmax->{'skill'}})) {
                $appeal = $skills{$lvmax->{'skill'}};
            } else {
                $appeal = $lvmax->{'skill'};
            }
            print "$appeal\n";
            
            print '| AppealDesc = ';
            my $desc = '';
            if($lvmax->{'skill_effect_type'} ~~ [4, 5, 9, 11, 2000, 2100, 2201, 2300, 2400, 2500, 2600] && $lvmax->{'trigger_type'} ~~ [1, 3, 4, 5, 6, 12, 100]) {
                if($lvmax->{'trigger_type'} == 1) {
                    $desc .= "Every $lvmax->{'trigger_value'} seconds, ";
                } elsif($lvmax->{'trigger_type'} == 3) {
                    $desc .= "For every $lvmax->{'trigger_value'} notes, ";
                } elsif($lvmax->{'trigger_type'} == 4) {
                    $desc .= "For every $lvmax->{'trigger_value'} hit combo string, ";
                } elsif($lvmax->{'trigger_type'} == 5) {
                    $desc .= "For every $lvmax->{'trigger_value'} points scored, ";
                } elsif($lvmax->{'trigger_type'} == 6) {
                    $desc .= "For every $lvmax->{'trigger_value'} perfects, ";
                } elsif($lvmax->{'trigger_type'} == 12) {
                    $desc .= "For every $lvmax->{'trigger_value'} perfects on a starred note, ";
                } elsif($lvmax->{'trigger_type'} == 100) {
                    my $sth2 = $dbh->prepare($triggerTargetQuery);
                    $sth2->execute($lvmax->{'unit_skill_id'});
                    
                    my $target = "";
                    while (my $targetEntry = $sth2->fetchrow_hashref) {
                        if ($target ne "") {
                            $target =~ s/members//;
                        }
                        $target .= $groups{$targetEntry->{'trigger_target'}};
                    }
                    
                    $desc .= "When the skills of all other $target have activated, ";
                }
                
                $desc .= "there is a";
                if($lvmax->{'activation_rate'} == 8 || $lvmax->{'activation_rate'} == 11 || $lvmax->{'activation_rate'} == 18 || ($lvmax->{'activation_rate'} >= 80 && $lvmax->{'activation_rate'} <= 89)) {
                    $desc .= "n";
                }
                $desc .= " $lvmax->{'activation_rate'}% chance of ";
                
                if($lvmax->{'skill_effect_type'} == 4) {
                    $desc .= "turning all greats in the next $lvmax->{'discharge_time'} seconds into perfects.";
                } elsif($lvmax->{'skill_effect_type'} == 5) {
                    $desc .= "turning all goods and greats in the next $lvmax->{'discharge_time'} seconds into perfects.";
                } elsif($lvmax->{'skill_effect_type'} == 9) {
                    $desc .= "recovering player's HP by $lvmax->{'effect_value'}.";
                } elsif($lvmax->{'skill_effect_type'} == 11) {
                    $desc .= "increasing player's score by $lvmax->{'effect_value'} points.";
                } elsif($lvmax->{'skill_effect_type'} == 2000) {
                    my $value = $lvmax->{'effect_value'} * 100 - 100;
                    $desc .= "increasing the activation rate of other skills by $value% for the next $lvmax->{'discharge_time'} seconds.";
                } elsif($lvmax->{'skill_effect_type'} == 2100) {
                    $desc .= "repeating the effect of the last activated skill of a different type.";
                } elsif($lvmax->{'skill_effect_type'} == 2201) {
                    $desc .= "increasing the score of all perfects in the next $lvmax->{'discharge_time'} seconds by $lvmax->{'effect_value'} points.";
                } elsif($lvmax->{'skill_effect_type'} == 2300) {
                    $desc .= "increasing the score of all notes based on the length of the current combo for the next $lvmax->{'discharge_time'} seconds.";
                } elsif($lvmax->{'skill_effect_type'} == 2500) {
                    my $value = int($lvmax->{'effect_value'});
                    $desc .= "increasing the skill level of the next skill that activates by $value.";
                } elsif($lvmax->{'skill_effect_type'} == 2400 || $lvmax->{'skill_effect_type'} == 2600) {
                    my $sth2 = $dbh->prepare($skillTargetQuery);
                    $sth2->execute($lvmax->{'unit_skill_id'});
                    
                    my $target = "";
                    while (my $targetEntry = $sth2->fetchrow_hashref) {
                        if ($target ne "") {
                            $target =~ s/members//;
                        }
                        $target .= $groups{$targetEntry->{'effect_target'}};
                    }
                    
                    if($lvmax->{'skill_effect_type'} == 2400) {
                        $desc .= "this card's attribute points becoming the same as another ${target}'s for the next $lvmax->{'discharge_time'} seconds.";
                    } elsif($lvmax->{'skill_effect_type'} == 2600) {
                        my $value = $lvmax->{'effect_value'} * 100 - 100;
                        
                        $desc .= "increasing the attribute points of $target by $value% for the next $lvmax->{'discharge_time'} seconds.";
                    }
                }
                
                print "$desc (Level 1)\n";
            } else {
                print "$lvmax->{'description'} (Level 1)\n";
            }
        }
        
        if($lvmax->{'center_skill'}) {
            print '| CenterName = ';
            if(exists($center{$lvmax->{'center_skill'}})) {
                $centerskill = $center{$lvmax->{'center_skill'}};
                print $centerskill, "\n";
            } else {
                $centerskill = $lvmax->{'center_skill'};
                print $centerskill, "\n";
            }
            
            print '| CenterDesc = ';
            my ($target, $source);
            if($lvmax->{'leader_skill_effect_type'} < 100) {
                $target = $source = $lvmax->{'leader_skill_effect_type'};
            } else {
                $lvmax->{'leader_skill_effect_type'} -= 100;
                {
                    use integer;
                    $source = $lvmax->{'leader_skill_effect_type'} / 10;
                }
                $target = $lvmax->{'leader_skill_effect_type'} % 10;
            }
            
            if($target == 1) { $target = "Smile"; }
            elsif($target == 2) { $target = "Pure"; }
            elsif($target == 3) { $target = "Cool"; }
            
            if($source == 1) { $source = "Smile"; }
            elsif($source == 2) { $source = "Pure"; }
            elsif($source == 3) { $source = "Cool"; }
            
            if($lvmax->{'leader_skill_effect_type'} < 10) {
                print "Increases $target points by $lvmax->{'main_center_value'}%";
            } else {
                print "Increases $target points by $lvmax->{'main_center_value'}% of $source points";
            }
            
            if($lvmax->{'extra_center_value'}) {
                print " and $groups{$lvmax->{'member_tag_id'}}' $target points by an extra $lvmax->{'extra_center_value'}%";
            }
            
            print ".\n";
        }
        
        print "}}\n''Above: ";
        
        if(!$promo && $q->param('added')) {
            if($q->param('added') eq "event" && ($lvmax->{'rarity'} == 1 || $lvmax->{'rarity'} == 3)) {
                print 'Initially awarded as a prize during the [[', $q->param('eventName'), ']] event.';
            } elsif($q->param('added') eq "today") {
                print 'Added on ', strftime('%B %e, %Y', localtime), '.';
                
                if($lvmax->{'rarity'} == 4 && $q->param('genVer') ne "Initial") {
                    my $sth2 = $dbh->prepare($pairQuery);
                    $sth2->execute($lvmax->{'unit_number'});
                    
                    my $row = $sth2->fetchrow_hashref;
                    if(defined $row) {
                        my $name = $names{$row->{'name'}};
                        print " Pairs with [[$name#$row->{'unit_number'}|$name (";
                        if($q->param('genVer')) { print $q->param('genVer'); }
                        print ' Ver.)]].';
                    } else {
                        print ' Pairs with ?.';
                    }
                }
            }
        }
        
        print "''\n\n";
        
        # card list entries
        $cardlist .= "{{ CardListEntry\n";
        $cardlist .= "| MemberID = $lvmax->{'unit_number'}\n";
        $cardlist .= "| MemberName = $name\n";
        
        $cardlist .= "| AttrColor = ";
        if($lvmax->{'attribute_id'} == 1) { $cardlist .= 'red'; }
        elsif ($lvmax->{'attribute_id'} == 2) { $cardlist .= 'green'; }
        elsif ($lvmax->{'attribute_id'} == 3) { $cardlist .= 'blue'; }
        else { $cardlist .= 'purple'; }
        $cardlist .= "\n";
        
        if(!$promo && $lvmax->{'eponym'} && $q->param('genVer')) {
            $cardlist .= "| Version = " . $q->param('genVer') . "\n";
        }
        
        $cardlist .= "| Note = ";
        if(!$promo && $q->param('added')) {
            if($q->param('added') eq "event" && ($lvmax->{'rarity'} == 1 || $lvmax->{'rarity'} == 3)) {
                $cardlist .= '[[' . $q->param('eventName') . ']] event prize';
            } elsif($q->param('added') eq "today") {
                $cardlist .= 'Added on ' . strftime('%B %e, %Y', localtime);
            }
        }
        $cardlist .= "\n";
        
        if($lv1 != $lvmax) {
            $cardlist .= "| HP1 = $lv1->{'hp'}\n";
            $cardlist .= "| Smile1 = $lv1->{'smile'}\n";
            $cardlist .= "| Pure1 = $lv1->{'pure'}\n";
            $cardlist .= "| Cool1 = $lv1->{'cool'}\n";
            
            if($lvmax->{'rarity'} != 1) {
                $cardlist .= "| HP2 = $lvsoft->{'hp'}\n";
                $cardlist .= "| Smile2 = $lvsoft->{'smile'}\n";
                $cardlist .= "| Pure2 = $lvsoft->{'pure'}\n";
                $cardlist .= "| Cool2 = $lvsoft->{'cool'}\n";
                
                $cardlist .= "| HP3 = $lvmax->{'hp'}\n";
                $cardlist .= "| Smile3 = $lvmax->{'smile'}\n";
                $cardlist .= "| Pure3 = $lvmax->{'pure'}\n";
                $cardlist .= "| Cool3 = $lvmax->{'cool'}\n";
            } else {
                $cardlist .= "| HP2 = $lvmax->{'hp'}\n";
                $cardlist .= "| Smile2 = $lvmax->{'smile'}\n";
                $cardlist .= "| Pure2 = $lvmax->{'pure'}\n";
                $cardlist .= "| Cool2 = $lvmax->{'cool'}\n";
            }
            
            if($lvmax->{'rarity'} != 1) {
                $cardlist .= "| Appeal = ";
                
                if($lvmax->{'rarity'} == 2) {
                    $cardlist .= $appeal;
                } else {
                    if($lvmax->{'skill_effect_type'} == 5) {
                        $cardlist .= 'Perfect Lock';
                    } elsif($lvmax->{'skill_effect_type'} == 9) {
                        $cardlist .= 'Healer';
                    } elsif($lvmax->{'skill_effect_type'} == 11) {
                        $cardlist .= 'Score Up';
                    } elsif($lvmax->{'skill_effect_type'} == 2000) {
                        $cardlist .= 'Skill Activation Up';
                    } elsif($lvmax->{'skill_effect_type'} == 2100) {
                        $cardlist .= 'Skill Repeat';
                    } elsif($lvmax->{'skill_effect_type'} == 2201) {
                        $cardlist .= 'Perfect Score Up';
                    } elsif($lvmax->{'skill_effect_type'} == 2300) {
                        $cardlist .= 'Combo Fever';
                    } elsif($lvmax->{'skill_effect_type'} == 2400) {
                        $cardlist .= 'Stat Synchro';
                    } elsif($lvmax->{'skill_effect_type'} == 2500) {
                        $cardlist .= 'Skill Level Boost';
                    } elsif($lvmax->{'skill_effect_type'} == 2600) {
                        $cardlist .= 'Stat Up';
                    }
                }
                
                $cardlist .= "\n";
                
                $cardlist .= "| CenterSkill = $centerskill\n";
            }
        }
        
        if(($lvmax->{'rarity'} >= 3 && $lvmax->{'rarity'} <= 5) && $q->param('added') && $q->param('added') eq "today" && !$promo) {
            $cardlist .= "| Highlight = yes\n";
        }
        
        $cardlist .= "}}\n";
    }
    
    print '</textarea>';
    print '<textarea rows = "20" cols = "150">', $cardlist, '</textarea>';
    $dbh->disconnect;
} elsif($q->param('assignments')) {
    my $out = '';
    
    my $dbh = DBI->connect("dbi:SQLite:dbname=../stuff/jp_all.db_", "", "", {
        PrintError => 0,
        RaiseError => 1,
        AutoCommit => 1,
        FetchHashKeyName => 'NAME_lc',
        });
    
    my $sth = $dbh->prepare($assignmentQuery);
    $sth->execute();
    
    my $assignment = $sth->fetchrow_hashref;
    
    my $sth2 = $dbh->prepare($prevAssignmentQuery);
    $sth2->execute($assignment->{'achievement_id'});
    my $prevName = $sth2->fetchrow_hashref->{'title'};
    
    my $count = 0;
    
    while($assignment) {
        my $next = $sth->fetchrow_hashref;
        my $name = $assignment->{'title'};
        
        $out .= '| ' . $assignment->{'stage_level'} . ' || ';
        $out .= $name . ' || ';
        
        my $nextName;
        if($next) {
            $nextName = $next->{'title'};
        }
        
        if($name =~ /Rank/) {
            $out .= 'Reach rank ' . $assignment->{'params1'} . ' || ';
            
            $out .= '1 Loveca Stone, 100000 G';
            $out .= ' || ';
            $out .= 'Clear "Rankを' . ($assignment->{'params1'} - 1) . 'にしよう！" assignment';
            
            $out .= "\n|-\n";
            
            $assignment = $next;
            next;
        } elsif($name =~ /ストーリー/) {
            $out .= 'Clear chapter ';
            $out .= $name =~ s/^.*?([\d]+).*?([\d]+).*$/$1-$2/r;
            $out .= ' of the Aqours story || ';
            
            if($assignment->{'achievement_id'} < 10000000) {
                my $subchapter = ($assignment->{'params1'} - 188) % 4;
                if($subchapter == 1 || $subchapter == 3) {
                    $out .= "[[$nextName]], 3000 G";
                } elsif($subchapter == 2) {
                    $out .= '3000 G';
                } else {
                    $out .= '3000 G, 1 Loveca Stone';
                }
            }
            
            $out .= ' || ';
        } elsif($name =~ /EXPERT/) {
            my $song = $name =~ s/【.*$//gr;
            
            $out .= "Clear [[$song]] on Expert difficulty || 1 Loveca Stone || ";
        } elsif($name =~ /一般生勧誘をしよう！/) {
            $out .= "Recruit 5 members from Aqours regular recruitment || 10000 G || ";
        } elsif($name =~ /ライブ！/) {
            $out .= 'Clear 5 ';
            
            if ($name =~ 'クール') {
                $out .= 'Cool-attribute ';
            } elsif ($name =~ 'ピュア') {
                $out .= 'Pure-attribute ';
            } elsif ($name =~ 'スマイル') {
                $out .= 'Smile-attribute ';
            }
            
            $out .= 'lives with at least one Aqours member in your unit || 1000 Friend Points || '
        } else {
            if($assignment->{'achievement_id'} < 10000000) {
                my $num = $name =~ s/[\D]//gr;
                if ($num) {
                    $out .= "Clear $num Aqours assignments || ";
                } else {
                    $out .= "Clear [[$name]] || ";
                }
                
                $out .= 'Aqours story chapter ';
                $out .= $nextName =~ s/^.*?([\d]+).*?([\d]+).*$/$1-$2/r;
                $out .= ' || ';
            } else {
                $out .= ' ||  || ';
            }
        }
        
        if($assignment->{'achievement_id'} < 10000000) {
            $out .= "Clear \"$prevName\" assignment";
        }
        
        $out .= "\n|-\n";
        $prevName = $name;
        $assignment = $next;
    }
    
    print '<p></p><textarea rows = "10" cols = "150">', $out, '</textarea>';
    $dbh->disconnect;
} elsif($q->param('songName')) {
    my $out = encode_utf8($q->param('songName'));
    
    my $dbh = DBI->connect("dbi:SQLite:dbname=../stuff/jp_all.db_", "", "", {
        PrintError => 0,
        RaiseError => 1,
        AutoCommit => 1,
        FetchHashKeyName => 'NAME_lc',
        });
    
    my $sth = $dbh->prepare($songDetailsQuery);
    $sth->execute($q->param('songName'));
    
    my $songAttr = 0;
    while(my $song = $sth->fetchrow_hashref) {
        if (!$songAttr) {
            $out .= ' - ';
            if ($song->{'attribute_icon_id'} == 1) {
                $out .= 'Smile';
            } elsif ($song->{'attribute_icon_id'} == 2) {
                $out .= 'Pure';
            } else {
                $out .= 'Cool';
            }
            $out .= "\n\n";
            $songAttr = 1;
        }
        $out .= 'Difficulty: ' . $song->{'stage_level'} . "\n\n";
        
        $out .= '{{ ';
        switch($song->{'difficulty'}) {
            case 1      { $out .= 'Easy'; }
            case 2      { $out .= 'Normal'; }
            case 3      { $out .= 'Hard'; }
            case [4..5] { 
                if($q->param('event')) {
                    $out .= 'Event';
                }
                $out .= 'Expert';
            }
            case 6      { $out .= 'Master'; }
        }
        $out .= "Song\n";
        
        $out .= '| ScoreC = ' . $song->{'c_rank_score'} . "\n";
        $out .= '| ScoreB = ' . $song->{'b_rank_score'} . "\n";
        $out .= '| ScoreA = ' . $song->{'a_rank_score'} . "\n";
        $out .= '| ScoreS = ' . $song->{'s_rank_score'} . "\n";
        $out .= '| ComboC = ' . $song->{'c_rank_combo'} . "\n";
        $out .= '| ComboB = ' . $song->{'b_rank_combo'} . "\n";
        $out .= '| ComboA = ' . $song->{'a_rank_combo'} . "\n";
        $out .= '| ComboS = ' . $song->{'s_rank_combo'} . "\n";
        $out .= "}}\n\n";
    }
    
    print '<p></p><textarea rows = "30" cols = "150">', $out, '</textarea>';
    $dbh->disconnect;
}

print $q->end_html;
