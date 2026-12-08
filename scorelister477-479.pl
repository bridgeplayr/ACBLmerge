#!/usr/bin/perl -w
#
# Create the LR results summary from an ACBLscor club event.  
# Decode the scorefile via ACBLgamedecode::decode which creates a complicated struct "$gm".
#
# 	Multiple sections: this is a bit tricky.  The "event" array can have 1 or more entries.
# 	If there is more than 1 event, then the "events" are separate (in that they are not
# 	combined and ranked together) despite the fact that they might have played the same
# 	boards.  If the sections are combined, rated the same, and ranked together, then each
# 	section will have its own 3-dim entry in the array "combining_and_ranking", plus there
# 	is only 1 "entry_id".  
# E.g. mentorship games: 
# "event_id" : 1,
# "combining_and_ranking" : [ [ [ "A" , "B" ] ] ],
#
# Compare this to, e.g. a 2 section game: one open, one limited, where each section is
# ranked separately.  The sections are treated as two separate 'events', and each has a
# unique "event_id".  "event_id" : 1,
# "combining_and_ranking" : [ [ [ "A" ] ] ],
#       "movement_type" : "Mitchell",
# "event_id" : 2,
# "combining_and_ranking" : [ [ [ "B" ] ] ],
#       "movement_type" : "Howell",
#  Sometimes, the two separate sections are in the same event:
#  "combining_and_ranking" : [ 
#                             [ [ "A" ] ], 
#                             [ [ "B" ] ] 
#                            ],
#
# In the first multiple section event, the boards are expected to be the same so that the
# two sections can be ranked together, and listed together in the board-recap table.  There
# will be a header table for each section, with either a single list of players if Howell,
# or separate NS and EW player list if Mitchell - but in any case, there will be a player
# list and header for each section.  The distinction is important since we want 1 output
# file if the sections are ranked together, but 2 files if the sections are NOT ranked
# together.  If the sections are ranked together, there is an extra field in the header
# labeled 'RANK WITH>', whose value is a list of other sections to be ranked with the
# current section.  (So for a section B header, the 'RANK WITH>' is followed by the
# character 'A'.)
#

use strict;
use FindBin;
use lib $FindBin::Bin;

use Config;
use JSON::PP;
use ACBLgamedecode;
use Time::Local;

# Exit codes
my $EXIT_SUCCESS          =   0;
my $EXIT_FILE_ERR         =  -2;
my $EXIT_EVENT_NOT_KNOWN  =  -4;
my $ERR_NOT_GAME_FILE    = -257;

my $VERSTR = '3.0.1';
# version history
#
# 3.0.1 Corrected epoch time calculation for modification date-time display
#       added use Time::Local for the epoch time calculations
# 3.0.0 Added home style pairs game; BAM; individual event;
# 2.1.0 Added score adjustments; more format corrections 
# 1.1.0 Added team handling; added handicapped pairs; corrected formatting 
# in sub pair_results for tied results in 2 section game with overalls

# 1.0.2 Reorganized event loop and sub print_board_results for combined 
# ranking results.

# 1.0.1 Added path name stripping of input file, and explicit path for
# output file.
# 			Changed format for board scores from " %-4u" to "%5d"

# 1.0 initial release

my ($scorefile, $ofname) ;

if (scalar(@ARGV) == 0) {
  (my $bname = $0) =~ s/.*[\\\/]//;

  print <<'DONE';
  
  Missing parameter

  Usage: $bname acblscore_file

	acblscore_file : ACBLscore game filename.  Example: 150712.ACE

	Produces a textual output file that is identical to the report that is
	created by ACBLscore using the Reports->Recap/Press > Screen/File (LR),
	option 8.  The output text file name(s) are derived from the input file
	name.  For example, for an evening game from July 12th, 2015, the
	input score file is 150712.ACE, and the results for section A are written
	to file 150712EA.TXT in the same folder as the score file,
	\\ACBLSCOR\\GAMEFILE.  (In the filename, E designates an Evening game, and
	A designates results for section A.)  If there are more than one
	section in the event, the program decides whether to combine the scores
	into a combined score result in one file, named, for example,
	150712EAB.TXT, or whether to create two separate results files, named,
	for example, 150712EA.TXT plus 150712EB.TXT.  The decision is determined
	by the director's game setup.

DONE
  print STDERR "$bname version $VERSTR\n";
	exit ($EXIT_SUCCESS);

}

my %unit;
$unit{2279819}=479;$unit{4826043}=479;$unit{7275080}=479;$unit{1976826}=479;$unit{1598813}=479;
$unit{6870708}=479;$unit{1026984}=479;$unit{6314104}=479;$unit{8264066}=479;$unit{7725426}=479;
$unit{8150168}=479;$unit{8801487}=479;$unit{9816844}=479;$unit{3606112}=479;$unit{3606015}=479;
$unit{M653459}=479;$unit{R221395}=479;$unit{N060567}=479;$unit{O345980}=479;$unit{9902945}=479;
$unit{9605282}=479;$unit{O237061}=479;$unit{O535321}=479;$unit{1208926}=479;$unit{4462025}=479;
$unit{8170967}=479;$unit{5552885}=479;$unit{9612289}=479;$unit{4657705}=479;$unit{5511453}=479;
$unit{J198688}=479;$unit{5483875}=479;$unit{R959947}=479;$unit{6700020}=479;$unit{7890990}=479;
$unit{M542266}=479;$unit{6515762}=479;$unit{1204106}=479;$unit{1204289}=479;$unit{2668033}=479;
$unit{9444157}=479;$unit{2279746}=479;$unit{2914409}=479;$unit{6555632}=479;$unit{R538658}=479;
$unit{7880251}=479;$unit{7880286}=479;$unit{8291950}=479;$unit{2279789}=479;$unit{4132165}=479;
$unit{2666383}=479;$unit{1880861}=479;$unit{5875080}=479;$unit{M102223}=479;$unit{6784127}=479;
$unit{L254518}=479;$unit{O902189}=479;$unit{M597222}=479;$unit{9524053}=479;$unit{J627066}=479;
$unit{P572077}=479;$unit{2637529}=479;$unit{P571305}=479;$unit{2482711}=479;$unit{P658982}=479;
$unit{2084252}=479;$unit{2667568}=479;$unit{K599856}=479;$unit{9484906}=479;$unit{9481982}=479;
$unit{8174520}=479;$unit{5739136}=479;$unit{1461427}=479;$unit{Q752311}=479;$unit{7305494}=479;
$unit{K773228}=479;$unit{K085259}=479;$unit{3282090}=479;$unit{L634507}=479;$unit{8206821}=479;
$unit{O445217}=479;$unit{5643244}=479;$unit{5507693}=479;$unit{9959939}=479;$unit{R713034}=479;
$unit{9715207}=479;$unit{9538631}=479;$unit{9444106}=479;$unit{5270545}=479;$unit{M995368}=479;
$unit{J366246}=479;$unit{Q601208}=479;$unit{Q460485}=479;$unit{O284043}=479;$unit{7358997}=479;
$unit{R977937}=479;$unit{9784535}=479;$unit{4476239}=479;$unit{1230522}=479;$unit{9775358}=479;
$unit{7624867}=479;$unit{2986531}=479;$unit{2986515}=479;$unit{P923589}=479;$unit{1098454}=479;
$unit{1976850}=479;$unit{R742204}=479;$unit{2161621}=479;$unit{8753393}=479;$unit{5070600}=479;
$unit{M371372}=479;$unit{Q730504}=479;$unit{9003185}=479;$unit{4462017}=479;$unit{2666979}=479;
$unit{2668491}=479;$unit{L072193}=479;$unit{M140095}=479;$unit{L087263}=479;$unit{9500081}=479;
$unit{2519569}=479;$unit{7303327}=479;$unit{7809336}=479;$unit{6280048}=479;$unit{5483883}=479;
$unit{9263926}=479;$unit{6178138}=479;$unit{8475059}=479;$unit{7765991}=479;$unit{L682110}=479;
$unit{R909753}=479;$unit{3087255}=479;$unit{Q702985}=479;$unit{3024733}=479;$unit{3024644}=479;
$unit{8580855}=479;$unit{8580863}=479;$unit{9524061}=479;$unit{8676593}=479;$unit{8624739}=479;
$unit{8624577}=479;$unit{9538623}=479;$unit{9999086}=479;$unit{6389201}=479;$unit{9444114}=479;
$unit{8583323}=479;$unit{3634302}=479;$unit{8650357}=479;$unit{2323389}=479;$unit{K408899}=479;
$unit{9263977}=479;$unit{5805201}=479;$unit{5805236}=479;$unit{Q701326}=479;$unit{R580794}=479;
$unit{9298649}=479;$unit{1125192}=479;$unit{7531931}=479;$unit{P957513}=479;$unit{Q700893}=479;
$unit{8312567}=479;$unit{3748669}=479;$unit{9264000}=479;$unit{4324382}=479;$unit{8208522}=479;
$unit{8307628}=479;$unit{1133993}=479;$unit{Q702411}=479;$unit{7526261}=479;$unit{3421392}=479;
$unit{3421406}=479;$unit{1235109}=479;$unit{J397168}=479;$unit{8704171}=479;$unit{L828069}=479;
$unit{Q912173}=479;$unit{1976915}=479;$unit{2398095}=479;$unit{3828077}=479;$unit{1114492}=479;
$unit{5514037}=479;$unit{8888612}=479;$unit{R943099}=479;$unit{K103583}=479;$unit{3370860}=479;
$unit{1494430}=479;$unit{Q366802}=479;$unit{J397141}=479;$unit{6871313}=479;$unit{7361033}=479;
$unit{8475067}=479;$unit{2674319}=479;$unit{O979718}=479;$unit{6228429}=479;$unit{P566050}=479;
$unit{9666575}=479;$unit{9666559}=479;$unit{9666567}=479;$unit{8773262}=479;$unit{8820457}=479;
$unit{2323257}=479;$unit{6805205}=479;$unit{O215777}=479;$unit{R740694}=479;$unit{R740708}=479;
$unit{8189668}=479;$unit{8766975}=479;$unit{8812608}=479;$unit{J620002}=479;$unit{9579834}=479;
$unit{7369174}=479;$unit{M584945}=479;$unit{K914417}=479;$unit{9816836}=479;$unit{J434330}=479;
$unit{P914520}=479;$unit{R724958}=479;$unit{O033288}=479;$unit{8332401}=479;$unit{2668718}=479;
$unit{O936261}=479;$unit{O936288}=479;$unit{3173232}=479;$unit{Q704236}=479;$unit{2518260}=479;
$unit{2518112}=479;$unit{3874605}=479;$unit{J179683}=479;$unit{2139634}=479;$unit{L946037}=479;
$unit{3630757}=479;$unit{R488154}=479;$unit{8702306}=479;$unit{6719643}=479;$unit{2052393}=479;
$unit{7582781}=479;$unit{7388187}=479;$unit{6575234}=479;$unit{Q203865}=479;$unit{6561918}=479;
$unit{7698437}=479;$unit{9207600}=479;$unit{1976796}=479;$unit{Q701954}=479;$unit{Q704767}=479;
$unit{2164698}=479;$unit{8641110}=479;$unit{O671330}=479;$unit{Q702144}=479;$unit{2556650}=479;
$unit{1226541}=479;$unit{5578973}=479;$unit{7629397}=479;$unit{8650055}=479;$unit{9444033}=479;
$unit{2983966}=479;$unit{8458707}=479;$unit{9396632}=479;$unit{Q701644}=479;$unit{9524002}=479;
$unit{L455688}=479;$unit{1237519}=479;$unit{5475066}=479;$unit{1976877}=479;$unit{9503013}=479;
$unit{3928543}=479;$unit{3928535}=479;$unit{9078592}=479;$unit{8646066}=479;$unit{O337554}=479;
$unit{3390020}=479;$unit{3390101}=479;$unit{7492472}=479;$unit{2030160}=479;$unit{9444076}=479;
$unit{7375336}=479;$unit{8596808}=479;$unit{8702438}=479;$unit{3251950}=479;$unit{6729991}=479;
$unit{8717648}=479;$unit{5390451}=479;$unit{7304455}=479;$unit{2672715}=479;$unit{P788940}=479;
$unit{P508832}=479;$unit{3904385}=479;$unit{8410712}=479;$unit{3102327}=479;$unit{2974088}=479;
$unit{3365034}=479;$unit{5993075}=479;$unit{4444965}=479;$unit{P056265}=479;$unit{N796946}=479;
$unit{3727114}=479;$unit{7889232}=479;$unit{8706859}=479;$unit{Q800855}=479;$unit{7420188}=479;
$unit{2847566}=479;$unit{6290485}=479;$unit{4971817}=479;$unit{4971809}=479;$unit{P520824}=479;
$unit{1270494}=479;$unit{9298673}=479;$unit{Q782466}=479;$unit{L863050}=479;$unit{3863069}=479;
$unit{8654182}=479;$unit{5739144}=479;$unit{Q701059}=479;$unit{Q701989}=479;$unit{M003020}=479;
$unit{R177841}=479;$unit{8521867}=479;$unit{9960554}=479;$unit{2323346}=479;$unit{7401833}=479;
$unit{8087679}=479;$unit{4777530}=479;$unit{2666405}=479;$unit{2675412}=479;$unit{Q670498}=479;
$unit{7321694}=479;$unit{6393314}=479;$unit{2038447}=479;$unit{8612749}=479;$unit{R104437}=479;
$unit{9524037}=479;$unit{Q972966}=479;$unit{4971752}=479;$unit{Q704406}=479;$unit{3606252}=479;
$unit{N527430}=479;$unit{R146849}=479;$unit{J679023}=479;$unit{1683241}=479;$unit{8275432}=479;
$unit{9467211}=479;$unit{7783914}=479;$unit{7783922}=479;$unit{2667541}=479;$unit{J434322}=479;
$unit{7080808}=479;$unit{8650063}=479;$unit{2035383}=479;$unit{Q320853}=479;$unit{4462734}=479;
$unit{8524653}=479;$unit{9971823}=479;$unit{5822289}=479;$unit{8813027}=479;$unit{8813019}=479;
$unit{8701504}=479;$unit{9524029}=479;$unit{J015680}=479;$unit{3861481}=479;$unit{4542290}=479;
$unit{N416809}=479;$unit{1938150}=479;$unit{P534914}=479;$unit{3021270}=479;$unit{2668785}=479;
$unit{2398109}=479;$unit{8584257}=479;$unit{4013999}=479;$unit{1309579}=479;$unit{2488477}=479;
$unit{9263950}=479;$unit{9263969}=479;$unit{6853986}=479;$unit{1598791}=479;$unit{8002037}=479;
$unit{3165078}=479;$unit{R743944}=479;$unit{7404514}=479;$unit{2279770}=479;$unit{O675212}=479;
$unit{7361041}=479;$unit{4065751}=479;$unit{2677407}=479;$unit{8841365}=479;$unit{9260048}=479;
$unit{1296213}=479;$unit{2084643}=479;$unit{9219501}=479;$unit{4618416}=479;$unit{J016903}=479;
$unit{Q841365}=479;$unit{K983966}=479;$unit{7344902}=479;$unit{5206634}=479;$unit{4618408}=479;
$unit{2698749}=479;$unit{5838754}=479;$unit{3177009}=479;$unit{N838754}=479;$unit{L661423}=479;
$unit{7303300}=479;$unit{9118225}=479;$unit{4995368}=479;$unit{1016903}=479;$unit{6730337}=479;
$unit{1300687}=479;

$unit{O127606}=477;$unit{Q815135}=477;$unit{K434806}=477;$unit{P889224}=477;$unit{K668270}=477;
$unit{Q680337}=477;$unit{J625187}=477;$unit{O502350}=477;$unit{Q683921}=477;$unit{K444674}=477;
$unit{R747613}=477;$unit{O722482}=477;$unit{L637921}=477;$unit{R204539}=477;$unit{K162822}=477;
$unit{O329470}=477;$unit{P766742}=477;$unit{N969069}=477;$unit{Q946418}=477;$unit{L997766}=477;
$unit{P515936}=477;$unit{J020234}=477;$unit{O729029}=477;$unit{N438470}=477;$unit{O449360}=477;
$unit{Q672644}=477;$unit{K125889}=477;$unit{O449107}=477;$unit{O390382}=477;$unit{N495385}=477;
$unit{Q797943}=477;$unit{J404717}=477;$unit{Q431213}=477;$unit{N153220}=477;$unit{J083163}=477;
$unit{5715504}=477;$unit{8740356}=477;$unit{K078546}=477;$unit{1201026}=477;$unit{Q680418}=477;
$unit{R149384}=477;$unit{Q815143}=477;$unit{L859797}=477;$unit{O928609}=477;$unit{8451389}=477;
$unit{K703017}=477;$unit{Q696667}=477;$unit{9155996}=477;$unit{K984369}=477;$unit{Q200696}=477;
$unit{6975429}=477;$unit{9523081}=477;$unit{R830642}=477;$unit{P369220}=477;$unit{4266501}=477;
$unit{8683611}=477;$unit{O285112}=477;$unit{M507924}=477;$unit{J625179}=477;$unit{P734069}=477;
$unit{Q704112}=477;$unit{Q037019}=477;$unit{3997758}=477;$unit{P913443}=477;$unit{Q228922}=477;
$unit{8147302}=477;$unit{M376439}=477;$unit{1385755}=477;$unit{M288653}=477;$unit{4976029}=477;
$unit{P610084}=477;$unit{6877982}=477;$unit{R701990}=477;$unit{3880427}=477;$unit{3136566}=477;
$unit{8680779}=477;$unit{8710066}=477;$unit{M908252}=477;$unit{P876327}=477;$unit{7389655}=477;
$unit{Q601844}=477;$unit{J127454}=477;$unit{6235875}=477;$unit{2434644}=477;$unit{3281663}=477;
$unit{J209612}=477;$unit{5444314}=477;$unit{R783989}=477;$unit{5454638}=477;$unit{4763718}=477;
$unit{M865707}=477;$unit{4088506}=477;$unit{4088522}=477;$unit{8797935}=477;$unit{9487980}=477;
$unit{1321684}=477;$unit{1061712}=477;$unit{K689154}=477;$unit{8212244}=477;$unit{3993477}=477;
$unit{O449093}=477;$unit{Q916403}=477;$unit{M740440}=477;$unit{9949291}=477;$unit{6310168}=477;
$unit{N162661}=477;$unit{6741460}=477;$unit{1265806}=477;$unit{6699901}=477;$unit{2283336}=477;
$unit{8659427}=477;$unit{7310714}=477;$unit{5979528}=477;$unit{5180392}=477;$unit{7303823}=477;
$unit{8360669}=477;$unit{5564530}=477;$unit{7745877}=477;$unit{7745869}=477;$unit{4642376}=477;
$unit{2434636}=477;$unit{8698473}=477;$unit{1760270}=477;$unit{3997723}=477;$unit{4992954}=477;
$unit{5979536}=477;$unit{2283328}=477;$unit{8378207}=477;$unit{9765727}=477;$unit{6738451}=477;
$unit{8803684}=477;$unit{6776590}=477;$unit{5367271}=477;$unit{2282879}=477;$unit{5367344}=477;
$unit{2283042}=477;$unit{6250556}=477;$unit{8175578}=477;$unit{7521693}=477;$unit{5056128}=477;
$unit{3157504}=477;$unit{1353985}=477;$unit{1393383}=477;$unit{6413854}=477;$unit{4504666}=477;
$unit{6773176}=477;$unit{1954474}=477;$unit{6235891}=477;$unit{9432728}=477;$unit{5017378}=477;
$unit{7403577}=477;$unit{9475117}=477;$unit{6754090}=477;$unit{9957049}=477;$unit{9083944}=477;
$unit{3026434}=477;$unit{1089595}=477;$unit{1994778}=477;$unit{9183035}=477;$unit{7507046}=477;
$unit{6787495}=477;$unit{4763505}=477;$unit{7307241}=477;$unit{7795726}=477;$unit{7301499}=477;
$unit{7386168}=477;$unit{4572718}=477;$unit{4572769}=477;$unit{5782775}=477;$unit{2580802}=477;
$unit{5112338}=477;$unit{5189187}=477;$unit{5189152}=477;$unit{5170877}=477;$unit{1760335}=477;
$unit{7972490}=477;$unit{6792618}=477;$unit{6039073}=477;$unit{9501061}=477;$unit{9469613}=477;
$unit{5193184}=477;$unit{5466210}=477;$unit{5226597}=477;$unit{7712642}=477;$unit{6776329}=477;
$unit{5782708}=477;$unit{2931044}=477;$unit{8812993}=477;$unit{1782266}=477;$unit{1782126}=477;
$unit{2663813}=477;$unit{1264141}=477;$unit{1782185}=477;$unit{6739148}=477;$unit{9685944}=477;
$unit{4166779}=477;$unit{6776337}=477;$unit{1782177}=477;$unit{5782783}=477;$unit{4166817}=477;
$unit{4166868}=477;$unit{3176509}=477;$unit{4166825}=477;$unit{6445802}=477;$unit{9708804}=477;
$unit{6758258}=477;$unit{9708820}=477;$unit{2998777}=477;$unit{7341415}=477;$unit{1760319}=477;
$unit{7504098}=477;$unit{5782791}=477;$unit{1760327}=477;$unit{3993507}=477;$unit{6758266}=477;
$unit{7407947}=477;$unit{5968208}=477;$unit{5204836}=477;$unit{3791440}=477;$unit{5109523}=477;
$unit{4088565}=477;$unit{1212389}=477;$unit{3233103}=477;$unit{2594625}=477;$unit{5216397}=477;
$unit{7401701}=477;$unit{6742068}=477;$unit{8465770}=477;$unit{9469672}=477;$unit{5367336}=477;
$unit{5161746}=477;$unit{6412629}=477;$unit{9474447}=477;$unit{3309363}=477;$unit{5162645}=477;
$unit{2908786}=477;$unit{2181665}=477;$unit{2181738}=477;$unit{1954458}=477;$unit{3309487}=477;
$unit{5220424}=477;$unit{2620804}=477;$unit{9750967}=477;$unit{3505723}=477;$unit{9750959}=477;
$unit{9570225}=477;$unit{5108942}=477;$unit{6768849}=477;$unit{9466118}=477;$unit{9570233}=477;
$unit{9527761}=477;$unit{4166655}=477;$unit{5188156}=477;$unit{1354027}=477;$unit{6872123}=477;
$unit{3011534}=477;$unit{1307592}=477;$unit{5108934}=477;$unit{3309495}=477;$unit{9515186}=477;
$unit{9515178}=477;$unit{8115532}=477;$unit{2282852}=477;$unit{4431138}=477;$unit{4431197}=477;
$unit{7386508}=477;$unit{8643075}=477;$unit{3662225}=477;$unit{3012050}=477;$unit{7310692}=477;
$unit{4906640}=477;$unit{6734839}=477;$unit{7365764}=477;$unit{2064324}=477;$unit{8902933}=477;
$unit{7321406}=477;$unit{2029405}=477;$unit{9769595}=477;$unit{4740440}=477;$unit{L997758}=477; 
$unit{R523081}=477;$unit{L136566}=477;$unit{3038386}=477;$unit{3038483}=477;$unit{O220924}=477; 
$unit{6057632}=477;$unit{5431948}=477;$unit{9118381}=477;$unit{9118438}=477;$unit{1232010}=477;
$unit{6985572}=477;$unit{5260027}=477;$unit{5260035}=477;$unit{9222715}=477;$unit{9144722}=477;
$unit{9126635}=477;$unit{K129647}=477;$unit{6985513}=477;$unit{6057616}=477;$unit{9256318}=477;
$unit{6057667}=477;$unit{6057659}=477;$unit{5316693}=477;$unit{9603433}=477;$unit{9130764}=477;
$unit{5189330}=477;$unit{9746323}=477;$unit{9226419}=477;$unit{9226400}=477;$unit{5316707}=477;
$unit{5316715}=477;$unit{9746323}=477;$unit{9226419}=477;$unit{9226400}=477;$unit{5316707}=477;
$unit{9518193}=477;$unit{1333445}=477;

$unit{3038416}=490;$unit{4971698}=490;$unit{9109285}=490;$unit{1879294}=490;$unit{N787904}=490;
$unit{8820724}=490;$unit{3039811}=490;$unit{3039978}=490;$unit{M892461}=490;$unit{1170872}=490;
$unit{M571061}=490;$unit{2434229}=490;$unit{6397298}=490;$unit{3927687}=490;$unit{M549716}=490;
$unit{2243946}=490;$unit{3611981}=490;$unit{8434514}=490;$unit{8471657}=490;$unit{L846156}=490;
$unit{4971620}=490;$unit{1264516}=490;$unit{M934172}=490;$unit{4934180}=490;$unit{4343018}=490;
$unit{8765073}=490;$unit{8412219}=490;$unit{L631664}=490;$unit{O611214}=490;$unit{1072242}=490;
$unit{1074865}=490;$unit{2076888}=490;$unit{5458889}=490;$unit{Q820716}=490;$unit{7349653}=490;



$scorefile = $ARGV[0]  ;

if ( not -s $scorefile ) {
	warn "Invalid scorefile: $scorefile does not exist or is zero length";
	exit ($EXIT_FILE_ERR);
}

my ($err, $gm) ;
my @Flt ; # A, B, C normally
my ($flt, $pnum1, $pnum2, $name1, $name2, $name3, $name4, $flt1pairs, $flt2pairs, $flt3pairs);
my ($yyyy, $mm, $dd) ;

my (@event_list, $emts, $smts, $mts, $rating, $Qual, $event, $event_name, $session_name, $car, 
		@combined_sections, $section_letter, $director, @mpt_factor, $section, $sanction,
		$event_code, @sections, $date, $club_num, $club, $slash_date, $time, $direction,
		$movement_type, $maximum_score, $board_top, @strat, $Overall_flag, $unit_rating, $icc, $handicapped,
		@stratlim, $nstrats, $MP_LIMITS, $pigpttype, @mpcolors, $is_howell, $Score_column,
		$highest_pairnum, @topkeyslist, $sctnptr, $pairptr, $pct, $eligible, $ranking_together, 
		$event_type, $event_scoring, $rounds, $boards_per_round, $teamptr, $nteams, $header_length, 
		$matchptr, $have_matches, $score_final, $adjusted, $ishomestyle, $isteams, $ispairs, $isbam,
		$isindy, @mp, @pg, $reason, $sra, $srb, $src, $ora, $orb, $orc, $qa, $qb, $qc );


  ($err, $gm) = ACBLgamedecode::decode($scorefile, undef, undef);

  if ($err == -257) {
    warn "Not an ACBLscore game file: $scorefile";
		exit ($EXIT_FILE_ERR);
} elsif ($err == -2 ) {
    warn "Error opening game file: $scorefile";
		exit ($EXIT_FILE_ERR);
} 

# special open for scorelister.pl
	$scorefile =~ s/.*[\\\/]//;  # strip off the path, if provided
	$ofname = '\\ACBLSCOR\\GAMEFILE\\' . $scorefile ;
	$ofname =~ s/\.AC//i ;
#	$ofname .= '.TXT' ;
	$ofname .= '477.CSV' ;
	$ofname = uc $ofname ;

	if (! open(RESULTS477, '>', $ofname)) {
 		warn "Unable to open/write: $ofname"; exit($EXIT_FILE_ERR);
	}  
	print "Creating file $ofname\n";
	print RESULTS477 "Player1\tPlayer2\tFlt\tMpScore\tPct\tUnit1\tUnit2\n";

	$ofname = '\\ACBLSCOR\\GAMEFILE\\' . $scorefile ;
	$ofname =~ s/\.AC//i ;
	$ofname .= '479.CSV' ;
	$ofname = uc $ofname ;

	if (! open(RESULTS479, '>', $ofname)) {
 		warn "Unable to open/write: $ofname"; exit($EXIT_FILE_ERR);
	}  
	print "Creating file $ofname\n";
	print RESULTS479 "Player1\tPlayer2\tFlt\tMpScore\tPct\tUnit1\tUnit2\n";

	$ofname = '\\ACBLSCOR\\GAMEFILE\\' . $scorefile ;
	$ofname =~ s/\.AC//i ;
	$ofname .= '490.CSV' ;
	$ofname = uc $ofname ;


	if (! open(RESULTS490, '>', $ofname)) {
 		warn "Unable to open/write: $ofname"; exit($EXIT_FILE_ERR);
	}  
	print "Creating file $ofname\n";
	print RESULTS490 "Player1\tPlayer2\tFlt\tMpScore\tPct\tUnit1\tUnit2\n";


@event_list = (keys $gm->{'event'} ) ;

$isteams = 0 ;
$ishomestyle = 0;
$ispairs = 0;
$isbam = 0;
$isindy = 0;
foreach my $e ( @event_list ) { # event=0,1, ...
	$event 				= $e ; # strange case where $e would not be a glovar
	$date         = $gm->{'event'}[$event]{'date'} ;
	$club         = $gm->{'event'}[$event]{'club'} ;
	$club_num     = $gm->{'event'}[$event]{'club_num'} ;
	$event_name   = $gm->{'event'}[$event]{'event_name'} ;
	$session_name = $gm->{'event'}[$event]{'session_name'} ;
	$car          = $gm->{'event'}[$event]{'combining_and_ranking'} ;
	$nstrats      = $gm->{'event'}[$event]{'nstrats'} ;
	$rating       = $gm->{'event'}[$event]{'rating'} ;
	$director     = $gm->{'event'}[$event]{'director'} ;
	$sanction     = $gm->{'event'}[$event]{'sanction'} ;
	$event_code   = $gm->{'event'}[$event]{'event_code'} ;
	$event_type   = $gm->{'event'}[$event]{'event_type'} ;
	$handicapped  = $gm->{'event'}[$event]{'handicap_type'} ;
	$emts         = $gm->{'event'}[$event]{'modification_timestamp'} ;

	@sections          = keys $gm->{'event'}[$event]{'section'} ; # list of all sections in this event
	@combined_sections = @{$car->[0][0]} ; # list of combined sections
	$ranking_together = (scalar @{$car->[0][0]} > 1) ; # flag indicating we are combining AND ranking more than 1 section

	$Qual = ($rating =~ /NAP/ or $rating =~ /GNT Club/ ) ; # either true or false
	$Qual = 0 if $gm->{'event'}[$event]{'strat'}[0]{'max_mp'}>0 and 
	              $gm->{'event'}[$event]{'strat'}[0]{'max_mp'} < 300 ; # no qual if limited game

	# Initialize Overall_flag=0 for the event, but not each section.  If Overalls are shown
	# for any section in the event, then all sections must show it.  Dumb.  So initialize for
	# the event, but don't reset the flag for each section.
	$Overall_flag = 0; 

	$unit_rating   = ($rating =~ /Unit Championship/ or $rating =~ /Unit Charity/) ; # either true or false
	$rating =~ s/NAP Club Level/North American Pairs - Club/ ; # Picky picky
	$rating =~ s/ACBL Wide Instant Matchpoints/ACBL Wide instant matchpoint / ; # Picky picky
	$rating =~ s/ACBL Wide Charity/ACBL wide Charity / ; # Picky picky
	$rating =~ s/Inter-Club Championship/Inter Club Championship/ ; # Picky picky
	$icc    = ($rating =~ /Inter Club Championship/) ; # for header
	$rating =~ s/GNT Club Level/Grand National Teams - Club/ ; # Picky picky
	$rating =~ s/GNT Fund Raiser/GNT Fund raiser/ ; # Picky picky
	$rating =~ s/Club Appreciation Team/Club Appreciation Team game/ ; # Picky picky
	$rating =~ s/Club Appreciation Game/Club Appreciation game/ ; # Picky picky
	$rating =~ s/Club Appreciation$/Club Appreciation game/ ; # Picky picky
	$rating =~ s/Unit Charity Game/Unit Charity/ ; # Picky picky
	# teams only
	$rating =~ s/Club Membership/Club ACBL Membership/ ; # Picky picky

	# initialize MP_LIMITS with strat A limit, then append the rest
	$MP_LIMITS = $gm->{'event'}[$event]{'strat'}[0]{'max_mp'} == 0 ? 'None' :
								$gm->{'event'}[$event]{'strat'}[0]{'max_mp'} ; 

	# traverse the strat struct to create the string following 'MP LIMITS>' plus 
	# create array @mpcolors containing the pigmented point type(s)
	foreach my $st (0..$nstrats-1) {
		$strat[$st]      = $gm->{'event'}[$event]{'strat'}[$st] if defined $gm->{'event'}[$event]{'strat'}[$st];

		$stratlim[$st]   = $strat[$st]->{'max_mp'} == '0'   ? 'None' : $strat[$st]->{'max_mp'} ;
		$stratlim[$st]   = $strat[$st]->{'max_mp'} == '301' ? 'NLM'  : $strat[$st]->{'max_mp'} ; # subst NLM for '301'
		$Flt[$st+1]      = $strat[$st]->{'letter'} ;
		$MP_LIMITS      .= '/' . "$stratlim[$st]" if $st > 0 ;
		$mpt_factor[$st] = $strat[$st]->{'mpt_factor'} ; 
		#

		# should create double array for mpcolors, one level for the strat, the inner level for the color;
		# but each strat is expected to have the same color breakdown, so no need for that extra level - but wait!
		# an inst mtchpt game offers gold - but only for section award in top strat.  So don't search 'overall' for colors,
		# instead, search 'section'!
		foreach $pigpttype ( keys $strat[$st]->{'pigmentation_breakdown'}{'section'} ) { # 0, 1, 2 if inst matchpt
			$mpcolors[$pigpttype] = $strat[$st]->{'pigmentation_breakdown'}{'section'}[$pigpttype]{'type'};
			# mpcolors[0] = 'R' or 'G'
			# mpcolors[1] = 'B' or 'R' and mpcolors[2] = 'B'
		}	
	}
	# if Club Masterpoint, or Club Championship, append the mpt_factor for each strat (100%, 80%, 70% Open)
	if ( $rating =~ m/^Club Ma/i or $rating =~ m/^Club Ch/i or $rating =~ m/Inter Club/i ) {
		if ($nstrats == 1 ) {
			if ( $mpt_factor[0] == 1 ) {
				$rating .= ' (Open)' ; # 1 section unlimited game
			} else {
				$rating .= sprintf " (%u%% Open)", 100*$mpt_factor[0] ; # 1 sect limited game
			}
		} elsif ($nstrats == 2 ) {
			$rating .= sprintf " (%u%%, %u%% Open)", 100*$mpt_factor[0], 100*$mpt_factor[1] ;
		} elsif ($nstrats == 3 ) {
			$rating .= sprintf " (%u%%, %u%%, %u%% Open)", 100*$mpt_factor[0], 100*$mpt_factor[1], 100*$mpt_factor[2] ;
		}
		$rating .= sprintf ", CLUB>%s", $club_num if ( $rating =~ m/Inter / ) ;
	} elsif ( $rating =~ m/STAC/ ) {
		$rating = sprintf "%s, CLUB>%s", $rating, $club_num ;
	}

		$event_scoring = $gm->{'event'}[$event]{'event_scoring'} ;
		$event_scoring =~ s/Victory Points/VICTORY POINT/ ; # picky picky
		$event_scoring =~ s/Win\/Loss/WIN-LOSS/ ; # picky picky

	my $OfileIsOpen = 0 ; # clumsy way to decide whether an fopen has occurred.
	# 'section' is a hash 'A', 'B', ...  , but if more than section in this event, check if car;
	# if not car, then open a new file for each section.
	# This huge struct contains the 'entry' (players) and 'board' (boards) structs
	foreach my $s ( @sections) { # $s = A, B ...
		$section = $s ;
		$sctnptr = $gm->{'event'}[$event]{'section'}{$section};
		$pairptr = $gm->{'event'}[$event]{'section'}{$section}{'entry'};

		# build the output filename based on the scorefile name - e.g. 150703.ACM produces 150703MA.txt (Morning Section A)
		# 150501.ACE produces 150501EAB.TXT (Evening Sections A&B combined and ranked together)
		# 150118.ACA produces 150118AA.TXT & 150118AB.TXT (Afternoon Sections A&B combined but ranked separately)
#		if ( $ranking_together ) { # don't reopen the file
#			$scorefile =~ s/.*[\\\/]//;  # strip off the path, if provided
#			$ofname = '\\ACBLSCOR\\GAMEFILE\\' . $scorefile ;
#			$ofname =~ s/\.AC//i ;
#			$ofname .= join '',@{$car->[0][0]} ;
#			$ofname .= '.TXT' ;
#			$ofname .= '.CSV' ;
#			$ofname = uc $ofname ;
#			if ( not $OfileIsOpen ) {
#				if (! open(RESULTS, '>', $ofname)) {
#  				warn "Unable to open/write: $ofname"; exit($EXIT_FILE_ERR)
#				}  
#				$OfileIsOpen++ ;
#			}
#		} else { # not ranking together; open a new file for each section
#			$scorefile =~ s/.*[\\\/]//;  # strip off the path, if provided
#			$ofname = '\\ACBLSCOR\\GAMEFILE\\' . $scorefile ;
#			$ofname =~ s/\.AC//i ;
#			$ofname .= "$section" ;
#			$ofname .= '.TXT' ;
#			$ofname .= '.CSV' ;
#			$ofname = uc $ofname ;

#			if (! open(RESULTS, '>', $ofname)) {
#  			warn "Unable to open/write: $ofname"; exit($EXIT_FILE_ERR);
#			}  
#		}	
		
		$rounds          = $sctnptr->{'rounds'};
		$section_letter  = $sctnptr->{'letter'};
		$maximum_score   = $sctnptr->{'maximum_score'};
		$smts          	 = $sctnptr->{'modification_timestamp'} ; # 2015-07-03T18:27:02 e.g.

		my $etime        = substr($emts,11,5); # event mod time
		my $stime        = substr($smts,11,5); # section mod time
		my $eepochtime   = timelocal (0,substr($emts,14,2), substr($emts,11,2), 
						                        substr($emts,8,2),  substr($emts,5,2)-1, 
																		substr($emts,0,4)-1900) ; # sec,min,hr,days,mons,yrs
		my $sepochtime   = timelocal (0,substr($smts,14,2), substr($smts,11,2), 
						                        substr($smts,8,2),  substr($smts,5,2)-1, 
																		substr($smts,0,4)-1900) ;

#		print "emts $emts, eepochtime=$eepochtime\n";
#		print "smts $smts, sepochtime=$sepochtime\n";
		# later (larger) gets printed.  maybe.
		if ( $eepochtime > $sepochtime ) {
			$mts           = $emts ;
			$time          = $etime ;
		} else {
			$mts           = $smts ;
			$time          = $stime ;
		}

		$time            = substr($mts,11,5);
		($yyyy,$mm,$dd)  = split('-',substr($mts,0,10));
		$slash_date      = join('/',$mm,$dd,$yyyy);

		if ( $event_type eq 'Pairs' ) {
			$ispairs         = 1 ;
			$isteams         = 0 ;
			$ishomestyle     = 0 ;
			$isbam           = 0 ;
			$isindy          = 0 ;
			$movement_type   = $sctnptr->{'movement_type'};
			$highest_pairnum = $sctnptr->{'highest_pairnum'}; 
			$is_howell       = $sctnptr->{'is_howell'};
			$board_top       = $sctnptr->{'board_top'};

			# Tricky to identify pair numbers, since if Howell, entries are numeric 1,2,3, ...
			# whereas, if Mitchell, entries are alpha 10E, 10N, 1E, 1N, 2E, 2N, ...

			# if there is a score adjustment, the header structure and all pair/team results must account for it
			# There is no global flag to indicate it, so you must traverse all entries and search for a non-zero
			# score_adjustment.
			for my $pr ( keys $pairptr ) {
				$adjusted += $pairptr->{$pr}{'score_adjustment'} ;
			}

			if ($is_howell) {
				$direction = '' ;
				&pair_header_table ($direction) ;
				&pair_award ($direction) ;

			} elsif ($movement_type =~ /Mitchell/i ) { # Mitchell
				$direction = 'N-S' ;
				&pair_header_table ($direction) ;
				&pair_award ($direction) ;

				$direction = 'E-W' ;
				&pair_header_table ($direction) ;
				&pair_award ($direction) ;
			}
#			print RESULTS "\n" ; # blank line before printing board list

#			if ( $ranking_together ) {
#				&print_board_results ($section, @combined_sections) ;
#			} else {
#				my @single_section = ( $section ) ;
#				&print_board_results ($section, @single_section) ;
#			}

		} elsif ( $event_type eq 'Teams' ) {
			$ispairs         = 0 ;
			$isteams         = 1 ;
			$ishomestyle     = 0 ;
			$isbam           = 0 ;
			$isindy          = 0 ;
			$nteams          = $sctnptr->{'nteams'};
			$boards_per_round= $sctnptr->{'boards_per_round'};

			$teamptr  = $gm->{'event'}[$event]{'section'}{$section}{'entry'};
			$matchptr = $gm->{'event'}[$event]{'section'}{$section}{'matches'};
			&team_header_table ;
			&team_award ;
			&team_recap ;
		} elsif ( $event_type eq 'BAM' ) {
			$ispairs         = 0 ;
			$isteams         = 0 ;
			$ishomestyle     = 0 ;
			$isbam           = 1 ;
			$isindy          = 0 ;
			$nteams          = $sctnptr->{'nteams'};
			$boards_per_round= $sctnptr->{'boards_per_round'};
			$movement_type   = $sctnptr->{'movement_type'};
			$is_howell       = $sctnptr->{'is_howell'};
			$board_top       = $sctnptr->{'board_top'};

			$highest_pairnum = $sctnptr->{'highest_teamnum'}; 

			$teamptr  = $gm->{'event'}[$event]{'section'}{$section}{'entry'};
			$direction = 'N-S' ;
			&pair_header_table ($direction) ;

			$direction = '' ; # now pretend it's a Howell
			&pair_award ($direction) ;

#			print RESULTS "\n" ; # blank line before printing board list

			if ( $ranking_together ) {
				&print_board_results ($section, @combined_sections) ;
			} else {
				my @single_section = ( $section ) ;
				&print_board_results ($section, @single_section) ;
			}

		} elsif ( $event_type eq 'Home Style Pairs' ) {
			$ispairs         = 0 ;
			$isteams         = 0 ;
			$ishomestyle     = 1 ; # flag to bypass ranking, etc
			$isbam           = 0 ;
			$isindy          = 0 ;
			$nteams          = 4 ; # we already know this value $sctnptr->{'nteams'};
			$boards_per_round= $sctnptr->{'boards_per_round'};

			$teamptr  = $gm->{'event'}[$event]{'section'}{$section}{'entry'};
			if ( exists $gm->{'event'}[$event]{'section'}{$section}{'matches'} ) {
				$matchptr = $gm->{'event'}[$event]{'section'}{$section}{'matches'};
				$have_matches = 1 ;
			} else {
				$have_matches = 0 ;
			}
			&team_header_table ;
			&team_award ;
			&team_recap if $have_matches ;
		} elsif ( $event_type eq 'Individual' ) {
			$ispairs         = 0 ;
			$isteams         = 0 ;
			$ishomestyle     = 0 ;
			$isbam           = 0 ;
			$isindy          = 1 ;
			$movement_type   = $sctnptr->{'movement_type'};
			$highest_pairnum = $sctnptr->{'highest_pairnum'}; 
			$is_howell       = $sctnptr->{'is_howell'};
			$board_top       = $sctnptr->{'board_top'};
			$boards_per_round= $sctnptr->{'boards_per_round'};

			# if there is a score adjustment, the header structure and all pair/team results must account for it
			# There is no global flag to indicate it, so you must traverse all entries and search for a non-zero
			# score_adjustment.
			for my $pr ( keys $pairptr ) {
				$adjusted += $pairptr->{$pr}{'score_adjustment'} ;
			}

			if ($is_howell) {
				$direction = '' ;
				&pair_header_table ($direction) ;
				&pair_award ($direction) ;
			} elsif ($movement_type =~ /Mitchell/i ) { # Mitchell
				$direction = 'N-S' ;
				&pair_header_table ($direction) ;
				&pair_award ($direction) ;

				$direction = 'E-W' ;
				&pair_header_table ($direction) ;
				&pair_award ($direction) ;
			}
			if ( $ranking_together ) {
				&print_board_results ($section, @combined_sections) ;
			} else {
				my @single_section = ( $section ) ;
				&print_board_results ($section, @single_section) ;
			}
		} else {
			warn "rg.pl not designed for $event_type events";
			exit($EXIT_EVENT_NOT_KNOWN) ;
		}
	} # foreach $s section
#	close RESULTS unless $ranking_together ; # use a different file for each section in $gm->{'event'}[] array, unless ...
} # foreach $e event

exit($EXIT_SUCCESS);

#########
# assign flt1pairs, flt2pairs, flt3pairs for this direction and set Overall_flag
sub count_pairs {
	my $direction = $_[0] ; # NS or EW
	my $d         = substr ($direction, 0, 1) ;

	$flt1pairs = 0; $flt2pairs = 0; $flt3pairs = 0;
	# Rather tricky to count strat A pairs if Mitchell, because there could be unequal # of pairs NS vs EW.
	if ( $ranking_together ) { # ranked together
		foreach my $s (@{$car->[0][0]}) {
			my $sptr = $gm->{'event'}[$event]{'section'}{$s};
			my $pptr = $gm->{'event'}[$event]{'section'}{$s}{'entry'};
			my $thisectionhighest_pairnum = $isbam ? $sptr->{'highest_teamnum'} : $sptr->{'highest_pairnum'}; 

			$flt1pairs += scalar ( keys $gm->{'event'}[$event]{'section'}{$s}{'entry'} );
		
			foreach my $pair (1..$thisectionhighest_pairnum) {
				my $pair_id = $isbam ? "$pair" : "$pair" . "$d" ; # number + 'N' or 'E' (Mitchell) or '' (Howell)
				next if ( not exists $pptr->{$pair_id} ) ; # skip over missing pairs
				$flt = $pptr->{"$pair_id"}{'strat_num'}; # 1=A,2=B,3=C
				$flt2pairs++ if $flt >= 2 ; 
				$flt3pairs++ if $flt == 3 ; 
				$Overall_flag++ if $pptr->{"$pair_id"}{'rank'}[0]{'overall_rank_low'} > 0 ; #check only A strat ([0]) since it's always there
			}
		}
		if (not $is_howell) { # do next only for Mitchell
			$flt1pairs /= 2 ; # halve it (e.g. if 19 NS+EW pairs, halved is 9.5
			$flt1pairs = sprintf "%.0f", $flt1pairs+0.1 ; # then round to next higher int - 10
		}
	} else { # may be > 1 section, but not ranked together,
	# So if Mitchell, count pairs in each section and direction separately.
	# If unequal NS and EW pairs, the number of A strat players is the greater of the NS or EW.  
	# Just count 'em all, and divide by two, round up,
	# E.g. 10NS + 9EW = 10 strat A (flight 1) pairs in each dir

		$flt1pairs = scalar ( keys $gm->{'event'}[$event]{'section'}{$section}{'entry'} );
		if (not $is_howell and not $isbam ) { # do next only for Mitchell
			$flt1pairs /= 2 ; # halve it (e.g. if 19 NS+EW pairs, halved is 9.5
			$flt1pairs = sprintf "%.0f", $flt1pairs+0.1 ; # then round to next higher int - 10
		}

		$highest_pairnum = $isbam ? $sctnptr->{'highest_teamnum'} : $sctnptr->{'highest_pairnum'}; 
		foreach my $pair (1..$highest_pairnum) {
			my $pair_id = $isbam ? "$pair" : "$pair" . "$d" ; # number + 'N' or 'E' (Mitchell) or '' (Howell)
			next if ( not exists $pairptr->{$pair_id} ) ; # skip over missing pairs
			$flt = $pairptr->{$pair_id}{'strat_num'}; # 1=A,2=B,3=C
			$flt2pairs++ if $flt >= 2 ; 
			$flt3pairs++ if $flt == 3 ; 
			$Overall_flag++ if $pairptr->{$pair_id}{'rank'}[0]{'overall_rank_low'} > 0 ; #check only A strat ([0]) since it's always there
#			print "searching for entry for pair $pair_id\n";
		}
	}
#	print "section $section $direction flt1pairs=$flt1pairs flt2pairs=$flt2pairs flt3pairs=$flt3pairs\n" ;
}
sub numerically { $a <=> $b };

sub alpha { $a cmp $b };

sub center { # return a centered string from a string plus field width
             # exactly 2 arguments are required
	my $istring = $_[0] ;
	my $fw      = $_[1] ;
	my ($ostring, $leadingspaces, $trailingspaces) ;
	if ( length $istring > $fw ) {
		$ostring = substr ($istring, 0, $fw) ; # if input string is longer than fw, truncate
	} else { # if # leading spaces ne # trailing spaces, put extra space in trailing
		$leadingspaces = sprintf "%.0f", (($fw - length $istring)/2) - 0.1 ;
		$trailingspaces= ($fw - $leadingspaces - length $istring) ;
		$ostring = (' ' x $leadingspaces) . "$istring" . (' ' x $trailingspaces) ;
	}
	return $ostring ;
}

sub pair_header_table {
	my $direction = $_[0] ;
	my $d         = substr ($direction, 0, 1) ;
	my $line ; # string
	my $other_section = '';

	$line = sprintf "\nEVENT>%-25s|SESSION>%-13s|SECTION> %s", $event_name, $session_name, $section_letter ;
	$line .= (sprintf " %3s", $direction) if $direction =~ m/\w-\w/ and !$isbam ;
	$line .= "\n" ;
#	print RESULTS "$line" ;
#	print RESULTS "------------------------,------ ------------,-------- --------------------------\n";
	if ( $rating =~ m/STAC/ ) {
		if ( $event_code ne '' ) {
			$line = sprintf "DATE>%-19s|SANCTION>%-10s| %10s %5s|EVENT CODE>%04u\n", $date, $sanction, $slash_date, $time, $event_code;
		} else {
			$line = sprintf "DATE>%-19s|SANCTION>%-10s| %10s %5s\n", $date, $sanction, $slash_date, $time;
		}
	} elsif ( ($unit_rating or $icc or $rating =~ m/ACBL wide Charity/) and $sanction ne '' ) {
		$line = sprintf "DATE>%-19s|SANCTION>%-10s| %10s %5s\n", $date, $sanction, $slash_date, $time;
	} else {
		$line = sprintf "DATE>%-19s|CLUB NO.>%-10u| %10s %5s\n", $date, $club_num, $slash_date, $time;
	}
#	print RESULTS "$line" ;
#	print RESULTS "---------------------,-- ------------------- -------------,---------------------\n";
	if ( not $ranking_together ) {
		$line = sprintf "DIR> %-16s|RATING>%-29s|MOVEMENT>%s\n", $director, $rating, 
				$movement_type eq 'Howell' ? 'ONE WINNER' : 
				   $movement_type eq 'Mitchell' ? $isbam ? 'B-A-M' : uc $movement_type : uc $movement_type;
	} else { # if more than 1 section, replace MOVEMENT> with RANK WITH>
		if ($section_letter eq $sections[0]) {
			$other_section = $sections[1] ;
		} elsif ($section_letter eq $sections[1]) {
			$other_section = $sections[0] ;
		} else {
			$other_section = '?' ; # hope we never get a 3-section game ...
		}
		$line = sprintf "DIR> %-16s|RATING>%-29s|RANK WITH>%s\n", $director, $rating, $other_section;
	}
#	print RESULTS "$line" ;
#	print RESULTS "------------,-------- ,-------------------------,--------- ---------------------\n";
	$line = sprintf "AVE>%7.1f |TOP> %3u |MP LIMITS>%-15s|CLUB>%-25s\n", $maximum_score/2, $board_top,   $MP_LIMITS, $club;
#	print RESULTS "$line" ;
#	print RESULTS "------------ --------- ------------------------- -------------------------------\n";

	&count_pairs ($direction) ;
	my ($PAIRSINSTRATstring, $spacefill, $line1, $line2, $line3, $line4) ; 
	# omit 'A=' if only 1 strat 
	if ($isindy) {
		$PAIRSINSTRATstring  = $nstrats   > 1 ? "PLAYERS IN STRAT $Flt[1]=$flt1pairs" : sprintf "PLAYERS> %2d", $flt1pairs; 
		$PAIRSINSTRATstring .= $nstrats   > 1 ?                 "/$Flt[2]=$flt2pairs" : '';
		$PAIRSINSTRATstring .= $nstrats   > 2 ?                 "/$Flt[3]=$flt3pairs" : '';
		$spacefill = 26 - length $PAIRSINSTRATstring ;
		$PAIRSINSTRATstring .= ' ' x $spacefill ;

		# print the part we worked so hard to form, then append the remainder of this line, and create the next 3 lines
		$line1 = sprintf "%s", $PAIRSINSTRATstring ; # plus space padding
		$line2 =         '--------------------------';
		$line3 =         'No Name                   ';
		$line4 =         '--------------------------';
	} else { # not indy
		$PAIRSINSTRATstring  = $nstrats   > 1 ? "PAIRS IN STRAT $Flt[1]=$flt1pairs" : sprintf "PAIRS> %2d", $flt1pairs if $ispairs; 
		$PAIRSINSTRATstring  = $nstrats   > 1 ? "TEAMS IN STRAT $Flt[1]=$flt1pairs" : sprintf "TEAMS> %2d", $flt1pairs if $isbam; 
		$PAIRSINSTRATstring .= $nstrats   > 1 ?               "/$Flt[2]=$flt2pairs" : '';
		$PAIRSINSTRATstring .= $nstrats   > 2 ?               "/$Flt[3]=$flt3pairs" : '';
		$spacefill = 49 - length $PAIRSINSTRATstring ;
		$PAIRSINSTRATstring .= ' ' x $spacefill ;

		# print the part we worked so hard to form, then append the remainder of this line, and create the next 3 lines
		$line1 = sprintf "%s", $PAIRSINSTRATstring ; # plus space padding
		$line2 =         '-------------------------------------------------';
		$line3 =         'No Name                   Name                   ';
		$line4 =         '-------------------------------------------------';
	}
	# Flt ?
	if ( $nstrats > 1 ) { # specify the flight only if there's > 1
		$line1 .=         ',---' ;
		$line2 .=         '|   ' ;
		$line3 .=         '|Flt' ;
		$line4 .=         ' ---' ;
	}
	# Qualifiers ?
	if ( $Qual ) {
		if ( $nstrats == 1 ) {
			$line1 .=         ',----' ;
			$line2 .=         '|    ' ;
			$line3 .=         '|Qual' ;
			$line4 .=         ' ----' ;
		}
		if ( $nstrats == 2 ) {
			$line1 .=         ',--------';
			$line2 .=         '|Qualify ' ;
			$line3 .= sprintf "| %-2s  %-2s ", $Flt[1], $Flt[2] ;
			$line4 .=         ' --------' ;
		}
		if ( $nstrats == 3 ) {
			$line1 .=         ',------------' ;
			$line2 .=         '| Qualifiers ' ;
			$line3 .= sprintf "| %s   %s   %s  ", $Flt[1], $Flt[2], $Flt[3] ;
			$line4 .=         ' ------------' ;
		}
	}
	# Overall ranking ?
	if ( $Overall_flag ) {
		if ( $nstrats == 1 ) {
			$line1 .=         ',------' ;
			$line2 .=         "| O'all" ;
			$line3 .=         '|  Rank' ;
			$line4 .=         ' ------' ;
		}
		if ( $nstrats == 2 ) {
			$line1 .=         ',-----------';
			$line2 .=         '|  Overall  ' ;
			$line3 .= sprintf "|Rnk-%s|Rnk-%s", $Flt[1], $Flt[2] ;
			$line4 .=         ' ----- -----' ;
		}
		if ( $nstrats == 3 ) {
			$line1 .=         ',-----------------' ;
			$line2 .=         '|      Overall    ' ;
			$line3 .= sprintf "|Rnk-%s|Rnk-%s|Rnk-%s", $Flt[1], $Flt[2], $Flt[3] ;
			$line4 .=         ' ----- ----- -----' ;
		}
	}
	# Section ranking
	# Note the column of the 'S' in 'Score'.  This is where the 'Totals' value goes. (%7.2f)
	if ($nstrats == 1 ) {
		$line1 .= ',------------' ;
		$line2 .= '|   Section  ' ;
		if ( $handicapped ) {
			$line3 .= '| Rank| Total' ;
		} else {
			$line3 .= '| Rank|Score ' ;
		}
		$line4 .= ' ----- ------' ;
		$Score_column = (length $line4) ;
		# extra columns if handicapped
		if ( $handicapped ) {
			$line1 .= ',-------,-------------' ;
			$line2 .= '|Handi- |   Section   ' ;
			$line3 .= '|  cap  |  Rank|Score ' ;
			$line4 .= ' ------- ------ ------' ;
		}
	}
	if ( $nstrats == 2 ) {
		$line1 .=         ',-------------------';
		$line2 .=         '|      Section      ' ;
		$line3 .= sprintf "|Rnk-%s|Rnk-%s| Score ", $Flt[1], $Flt[2] ;
		$line4 .=         ' ----- ----- -------' ;
		$Score_column = (length $line4) ;
	}
	if ( $nstrats == 3 ) {
		$line1 .=         ',-------------------------' ;
		$line2 .=         '|           Section       ' ;
		$line3 .= sprintf "|Rnk-%s|Rnk-%s|Rnk-%s| Score ", $Flt[1], $Flt[2], $Flt[3] ;
		$line4 .=         ' ----- ----- ----- -------' ;
		$Score_column = (length $line4) ;
	}
	# Pct
		$line1 .= ',------';
		$line2 .= '|      ';
		$line3 .= '| Pct  ';
		$line4 .= ' ------';
	# Score Adjustment?
		if ($adjusted) {
			$line1 .= ',--------';
			$line2 .= '|        ';
			$line3 .= '| Adjust ';
			$line4 .= ' --------';
		}
	# The End
	# Note the column of the 'F' in 'Final'.  This is where the award value goes. (%6.2f)
	# If there is more than one pigmented point-type, that award is printed on the next line.
	# It would be nice if they lined up.
	if ($nstrats > 1 ) {
		if ($Overall_flag) {
			$line1 .= ",---------,\n";
			$line2 .= "|Final    |\n";
			$line3 .= "|Awards   |\n";
			$line4 .= " --------- \n";
		} else {
			$line1 .= ",---------,\n";
			$line2 .= "|Section  |\n";
			$line3 .= "|Awards   |\n";
			$line4 .= " --------- \n";
		}
	} else {
		if ($Overall_flag) {
			$line1 .= ",---------,\n";
			$line2 .= "|Final    |\n";
			$line3 .= "|Awards   |\n";
			$line4 .= " --------- \n";
		} else {
			$line1 .= ",------,\n";
			$line2 .= "|Sect. |\n";
			$line3 .= "|Awards|\n";
			$line4 .= " ------ \n";
		}
	}
#	print RESULTS "$line1";
#	print RESULTS "$line2";
#	print RESULTS "$line3";
# 	print RESULTS "$line4";
}

sub pair_award {
	my $d = substr($_[0],0,1) ;
	my $total_score = 0 ;
	my ($line, $line2 , $line3) ;
	my $mppadding ;
	my $score_unscaled ;
	my $total_handicap ;
	my $total_unscaled ;
# hash %Clr defines a 3-character string for each 1-character pigmentation
	my %Clr = ( 'R','Red', 'B','Blk', 'G','Gold', 'S','Sil' ) ; # G=Gold for pairs, Gld for teams
	my $total_adjustment = 0 ;

	foreach my $pair (1..$highest_pairnum) {
		my $pair_id = "$pair" . "$d" ; # number + 'N' or 'E' (Mitchell) or '' (Howell)
		if ( not exists $pairptr->{$pair_id} ) { ; # skip over missing pairs
#			print RESULTS "\n\n" unless $pair == $highest_pairnum;
			next ;
		}
		$pct           = $pairptr->{$pair_id}{'pct'};
		$eligible      = $pairptr->{$pair_id}{'eligibility'}; # not eligible if > 0
		$score_final   = $pairptr->{$pair_id}{'score_final'};
		$score_unscaled= $pairptr->{$pair_id}{'score_unscaled'};
		$flt           = $pairptr->{$pair_id}{'strat_num'};
		$name1         = $pairptr->{$pair_id}{'player'}[0]{'fname'} .
	                  " $pairptr->{$pair_id}{'player'}[0]{'lname'}";
		$name2         = $pairptr->{$pair_id}{'player'}[1]{'fname'} .
	             	    " $pairptr->{$pair_id}{'player'}[1]{'lname'}" unless $isindy ;
		$pnum1         = $pairptr->{$pair_id}{'player'}[0]{'pnum'} ;
		$pnum2         = $pairptr->{$pair_id}{'player'}[1]{'pnum'} ;
		$name3         = $pairptr->{$pair_id}{'player'}[2]{'fname'} .
	                  " $pairptr->{$pair_id}{'player'}[2]{'lname'}" if $isbam ;
		$name4         = $pairptr->{$pair_id}{'player'}[3]{'fname'} .
	             	    " $pairptr->{$pair_id}{'player'}[3]{'lname'}" if $isbam ;
		$total_score   += $score_final ; # keep a running total of the score

#		print "name1 $name1 $pnum1 name2 $name2 $pnum2\n";
		# assign MP award, plus its color and reason for this pair (team if isbam)
		foreach my $index (0 .. $#mpcolors) { # 0, 1, ...
			if ( exists $pairptr->{$pair_id}{'award'} ) { # win anything today?
				if ( exists $pairptr->{$pair_id}{'award'}{'total'}[$index] ) {
					$mp[$index]   = $pairptr->{$pair_id}{'award'}{'total'}[$index][0] ; # MP award amount
					$pg[$index]   = $pairptr->{$pair_id}{'award'}{'total'}[$index][1] ; # MP single letter color 
					$reason       = $pairptr->{$pair_id}{'award'}{'total'}[$index][2] ; # 'SA' or 'OB' etc.
				} else {
					$mp[$index] = 0 ; # alas, no award, at least for this color
					$pg[$index] = '' ;
					$reason     = '' ;
				}
			} else {
				$mp[$index] = 0 ; # alas, no award at all
				$pg[$index] = '' ;
				$reason     = '' ;
			}
		}
		if ($handicapped ) {
			if ( exists $pairptr->{$pair_id}{'award'} ) { # win anything today?
				if ( exists $pairptr->{$pair_id}{'award'}{'total'}[1] ) { # check for case of zero award after handicap
					$mp[1]   = $pairptr->{$pair_id}{'award'}{'total'}[1][0] ; # MP award amount
					$pg[1]   = $pairptr->{$pair_id}{'award'}{'total'}[1][1] ; # MP single letter color 
					$reason  = $pairptr->{$pair_id}{'award'}{'total'}[1][2] ; # 'SA' or 'OB' etc.
				} else {
					$mp[1]   = 0 ;
					$pg[1]   = '' ; 
					$reason  = '' ;
				}
			} else {
				$mp[1]   = 0 ;
				$pg[1]   = '' ; 
				$reason  = '' ;
			}
		}
		# Strat A section rank, overall rank and possible qual
		# Rank can include ties - 1/2  or 3/5.  First # is _rank_low, second # is _rank_high
		my $sral = $pairptr->{$pair_id}{'rank'}[0]{'section_rank_low'} ;
		my $srah = $pairptr->{$pair_id}{'rank'}[0]{'section_rank_high'} ;
		$sra = $sral > 0 ? $sral : '.' ; # either a number or a dot
		$sra.= $srah > 0 ? "/$srah" : '' ; # tied?
		$sra = ' NE' if $eligible == 10 and $flt == 1 ;
		my $oral = $pairptr->{$pair_id}{'rank'}[0]{'overall_rank_low'} ;
		my $orah = $pairptr->{$pair_id}{'rank'}[0]{'overall_rank_high'} ;
		$ora = $oral > 0 ? $oral : '.' ;
		$ora.= $orah > 0 ? "/$orah" : '' ;
		$ora = 'NE ' if $eligible == 10 and $flt == 1 ;
		$qa = $pairptr->{$pair_id}{'rank'}[0]{'qual_flag'} > 0 ? 'Q' : ' ';

		# Strat B section rank, overall rank and possible qual
		# if this player is in flight B or C, they are eligible for strat A ranking too
		if ( $flt > 1 ) { # flight B or C
			my $srbl = $pairptr->{$pair_id}{'rank'}[1]{'section_rank_low'} ;
			my $srbh = $pairptr->{$pair_id}{'rank'}[1]{'section_rank_high'} ;
			$srb = $srbl > 0 ? $srbl : '.' ; # either a number or a dot
			$srb.= $srbh > 0 ? "/$srbh" : '' ; # tied?
			$srb = ' NE' if $eligible == 10 and $flt == 2 ;
			my $orbl = $pairptr->{$pair_id}{'rank'}[1]{'overall_rank_low'} ;
			my $orbh = $pairptr->{$pair_id}{'rank'}[1]{'overall_rank_high'} ;
			$orb = $orbl > 0 ? $orbl : '.' ;
			$orb.= $orbh > 0 ? "/$orbh" : '' ;
			$orb = 'NE ' if $eligible == 10 and $flt == 2 ;
			$qb = $pairptr->{$pair_id}{'rank'}[1]{'qual_flag'} > 0 ? 'Q' : ' ';
		} else { $srb = $orb = '.' ; $qb = ' ' ; }

		# Strat C section rank, overall rank and possible qual
		# if this player is in flight C, they are eligible for strat A & B ranking too
		if ( $flt > 2 ) { # flight C only
			my $srcl = $pairptr->{$pair_id}{'rank'}[2]{'section_rank_low'} ;
			my $srch = $pairptr->{$pair_id}{'rank'}[2]{'section_rank_high'} ;
			$src = $srcl > 0 ? $srcl : '.' ; # either a number or a dot
			$src.= $srch > 0 ? "/$srch" : '' ; # tied?
			$src = ' NE' if $eligible == 10 and $flt == 3 ;
			my $orcl = $pairptr->{$pair_id}{'rank'}[2]{'overall_rank_low'} ;
			my $orch = $pairptr->{$pair_id}{'rank'}[2]{'overall_rank_high'} ;
			$orc = $orcl > 0 ? $orcl : '.' ;
			$orc.= $orch > 0 ? "/$orch" : '' ;
			$orc = 'NE ' if $eligible == 10 and $flt == 3 ;
			$qc = $pairptr->{$pair_id}{'rank'}[2]{'qual_flag'} > 0 ? 'Q' : ' ';
		} else { $src = $orc = '.' ; $qc = ' ' ; }

		if ($isindy) {
			$line  = sprintf "%2u %-23s",      $pair, $name1 ;
		} else {
			$line  = sprintf "%2u %-23s%-23s", $pair, $name1, $name2 ;
			$line3 = sprintf "   %-23s%-22s" ,        $name3, $name4 if $isbam ;
		}
		$line .= ' '; # 1 space after end of Name field

		# Flight - print flight only if more than 1 strat
		if ($nstrats > 1 ) {
			$line .= center ($Flt[$flt],3) ;
			$line .= ' '; # 1 space at end of Flt field
		}
		# Qual ?
		if ( $Qual ) {
			if ($nstrats == 1 ) {
				$line .= center ($qa,3) . ' ' ; # 3 char Qual field + 1 space
			}
			if ($nstrats == 2 ) {
				$line .= center ($qa,3) . ' ' . center ($qb,3) . ' ' ;
			}
			if ($nstrats == 3 ) {
				$line .= center ($qa,3) . ' ' . center ($qb,3) . ' ' . center ($qc,3) . ' ';
			}
			$line .= ' '; # 1 space delimiter at end of Qual field
		}
		# Overall ranking ? - 5 char field, centered under the n in Rnk-A if 2 or 2 or 3 strats!!
		if ( $Overall_flag ) {
			if ( $nstrats == 1) {
				$ora = ' ' if $ora eq '.' ;
				$line .= ' ' . center ($ora,3) . '   '; # 6 char field - ( 1 leading sp, 3 char string with 2 trailing spaces) + space delimiter
			} else {
				$line .= center ($ora,3) . '   '; # 5 char field - ( 3 char string with 2 trailing spaces) + space delimiter
			}
			if ( $nstrats > 1 ) { 
				$line .= center($orb,3) . '  '; # 5 char field 
				if ( $nstrats == 2 ) { # no trailing space if only 2 strats,
					$line .= '|' ; # if no more strats
				} else {
					$line .= ' ' ; # if strat C is next
				}
			}
			if ( $nstrats > 2 ) { 
				$line .= center($orc,3) . '  |'; # 5 char field + | delimiter
			}
		}

		if ( $handicapped ) {
			my $hsral = $pairptr->{$pair_id}{'rank'}[0]{'section_rank_low'} ; # rank after handicapping
			my $hsrah = $pairptr->{$pair_id}{'rank'}[0]{'section_rank_high'} ; # rank after handicapping
			my $hsra  = $hsral > 0 ? $hsral : ' ' ; # either a number or a space
				 $hsra .= $hsrah > 0 ? "/$hsrah" : '' ; # tied?

			my $usral = $pairptr->{$pair_id}{'rank'}[1]{'section_rank_low'} ; # unscaled rank 
			my $usrah = $pairptr->{$pair_id}{'rank'}[1]{'section_rank_high'} ; # unscaled rank
			my $usra  = $usral > 0 ? $usral : ' ' ; # either a number or a space
				 $usra .= $usrah > 0 ? "/$usrah" : '' ; # tied?

			$line .= center ($hsra,3) . '   ' ; # Section rank: 3 char rank field + 2 spaces, then single space delimiter
			my $handicap = $score_final - $score_unscaled ;
			$line .= sprintf "%6.2f %7.2f ", $score_final, $handicap ;
			$total_handicap += $handicap       if $handicapped ;
			$total_unscaled += $score_unscaled if $handicapped ;
			$line .= ' ' . center ($usra,3) . '   ' ; # Section rank: 1 sp + 3 char rank field + 2 spaces, then single space delimiter
			$line .= sprintf "%6.2f", $score_unscaled ;
		} else { # not handicapped ...
			# Section ranking - centered under the - in Rnk-A if Overalls!!
			# Section ranking - centered under the k in Rnk-A if NOT Overalls!!
			$sra = ' ' if $sra eq '.' and $nstrats == 1 ; # omit '.' if only 1 strat
			if ( $nstrats == 1 ) { 
				if ( $Overall_flag ) {
					$line .= center ($sra,3) . '   ' ; # Section rank: 3 char rank field + 2 spaces, then single space delimiter
				} else {
					$line .= center ($sra,3) . '   ' ; # Section rank: 3 char rank field + 2 spaces, then single space delimiter
				}
			}
			if ( $nstrats > 1 ) { 
				if ( $Overall_flag ) {
					$line .= '  ' . center ($sra,3) . '   ' . center ($srb,3) ;
				} else {
					$line .= center ($sra,5) . ' ' . center ($srb,5) ; 
				}
				if ( $nstrats > 2 ) { # no trailing space if only 2 strats,
					$line .= ' ' ;      # if strat C is next
				}
			}
			if ( $nstrats > 2 ) { 
				if ( $Overall_flag ) {
					$line .= '  ' . center ($src,3) ;
				} else {
					$line .= center ($src,5) ; 
				}
			}
		}

		# Score
		$line .= ' ' if $Overall_flag and $nstrats > 1 ; # if Overalls, score is offset 1 char to the right!
		if ( $nstrats == 1 ) {
			$line .= (sprintf "%6.2f", $score_final) if not $handicapped ;
		} else {
			$line .= (sprintf " %7.2f", $score_final) if not $handicapped ;
		}
		# Pct
		$line .= sprintf " %6.2f", $pct ;
		# Score Adjustment
		if ( $adjusted ) {
			$total_adjustment += $pairptr->{$pair_id}{'score_adjustment'} ;
			if ( $pairptr->{$pair_id}{'score_adjustment'} != 0 ) {
				$line .= sprintf "    %-4.2f", $pairptr->{$pair_id}{'score_adjustment'} ;
			} else {
				$line .= ' ' x 8 ;
			}
		}
		# Award amount
		if ($handicapped) {
			if ( $mp[0] > 0 ) {
				if ( exists $mp[1] ) {
					$line .= sprintf " %5.2f ", $mp[0] + $mp[1] ;
				} else {
					$line .= sprintf " %5.2f ", $mp[0] ;
				}
			} elsif ( exists $mp[1] and $mp[1] > 0 ) { # if handicapped, maybe earned only handicapped award 
				$line .= sprintf " %5.2f ", $mp[1] ;
			} else { # no winnings today ...
				$line .= '       ' ; # fieldwidth=7
			}
			$line .= "\n\n" if ! $isindy ;
#			print RESULTS "$line" ;
		} else { # not handicapped
			if ( $mp[0] > 0 ) {
				$line .= sprintf " %5.2f", $mp[0] ;
			} else { # no winnings today ...
				$line .= '       ' ;
			}
			# ? append mp Award color or reason? 'Red' or '(SA)'  who knows?
			# Best guess - if more than one mpcolor, omit reason, append 3-character color; if only one color, add reason in ()
			if ( scalar @mpcolors > 1 ) {  # if more than one possible color award
				$mppadding = (length $line) - 5 ; # offset second line by this many spaces
				if ( $mp[0] > 0 ) {
					$line .= sprintf "%-4s\n", $Clr{$pg[0]} ; # append the 3-char color
				} else {
					$line .= "   \n" if $nstrats > 1; 
					$line .= "   \n" if $nstrats == 1; 
				}
				if ( $mp[1] > 0 ) { # should always be true.  If there was more than 1 color award and you won color 1, 
														# you will almost have had to win some color 2 award too.
					if ( $pg[0] eq 'G' ) { # if first award was Gold, combine the red/black in the next line (Inst MP game)
						$line2 = ' ' x $mppadding ; # padding spaces for second line containing second color award
						my $RBcombined = 'R/B' ; # special case
						$line2.= sprintf "%5.2f%-4s\n", $mp[1]+$mp[2], $RBcombined; # add a second line with second color award amount
					} else { # only 2 colors, usually R & B
						$line2 = ' ' x $mppadding ; # padding spaces for second line containing second color award
						$line2.= sprintf "%5.2f%-4s\n", $mp[1], $Clr{$pg[1]}; # add a second line with second color award amount
					}
				} else {
					$line2 ="\n";
				}
#				print RESULTS "$line" ;
#				print RESULTS "$line2" ;
			} else { # regular club black points so just append the reason, then add a blank line
				if ( $mp[0] > 0 ) {
					if ( $nstrats > 1 ) {
						$reason =~ s/S// if not $Overall_flag ; # strip off 'S' from 'SA' reason if no overalls
						$line .= sprintf "(%s)", $reason ;
						$line .= ' ' if not $Overall_flag;
					} else { # if nstrats==1 and Overall_flag is true, add (O) for reason
						$reason =~ s/A// ; # strip off 'A' from 'O/SA' reason if only 1 strat 
						$line .= sprintf "(%s)", $reason if $Overall_flag ;
						$line .= ' '; # reason not req'd if only 1 strat
					}
				} else { # no winnings today ...
						$line .= '   ' if $nstrats == 1 and $Overall_flag ;
						$line .= '   ' if $nstrats > 1 ;
				}
				if ($isbam) {
#					print RESULTS "$line\n\n"  ;
#					print RESULTS "$line3\n\n" ;
				} elsif ($isindy) {
#					print RESULTS "$line\n\n" ;
				} else { # ispairs
#					print RESULTS "\n\n$line" ;
					my $unit1="unk" ;
					my $unit2="unk" ;
					my $otherpnum1;
					my $otherpnum2;
					if ( exists $unit{$pnum1} ) {
						$unit1=$unit{$pnum1} ;
					} elsif ( $pnum1 =~ /^\d/ ) { # change first char from number to letter 
						# print "$pnum1 not found.\n";
						$otherpnum1=$pnum1;
						$otherpnum1 =~ s/^1/J/ ;
						$otherpnum1 =~ s/^2/K/ ;
						$otherpnum1 =~ s/^3/L/ ;
						$otherpnum1 =~ s/^4/M/ ;
						$otherpnum1 =~ s/^5/N/ ;
						$otherpnum1 =~ s/^6/O/ ;
						$otherpnum1 =~ s/^7/P/ ;
						$otherpnum1 =~ s/^8/Q/ ;
						$otherpnum1 =~ s/^9/R/ ;
						# print "Changing to $otherpnum1 and retrying\n";
						$unit1=$unit{$otherpnum1} if exists $unit{$otherpnum1};
					} else { # change first char from letter to number 
						# print "$pnum1 not found.\n";
						$otherpnum1=$pnum1;
						$otherpnum1 =~ s/^J/1/ ;
						$otherpnum1 =~ s/^K/2/ ;
						$otherpnum1 =~ s/^L/3/ ;
						$otherpnum1 =~ s/^M/4/ ;
						$otherpnum1 =~ s/^N/5/ ;
						$otherpnum1 =~ s/^O/6/ ;
						$otherpnum1 =~ s/^P/7/ ;
						$otherpnum1 =~ s/^Q/8/ ;
						$otherpnum1 =~ s/^R/9/ ;
						# print "Changing to $otherpnum1 and retrying\n";
						$unit1=$unit{$otherpnum1} if exists $unit{$otherpnum1};
					}
					if ( exists $unit{$pnum2} ) {
						$unit2=$unit{$pnum2} ;
					} elsif ( $pnum2 =~ /^\d/ ) { # change first char from number to letter 
						# print "$pnum2 not found.\n";
						$otherpnum2=$pnum2;
						$otherpnum2 =~ s/^1/J/ ;
						$otherpnum2 =~ s/^2/K/ ;
						$otherpnum2 =~ s/^3/L/ ;
						$otherpnum2 =~ s/^4/M/ ;
						$otherpnum2 =~ s/^5/N/ ;
						$otherpnum2 =~ s/^6/O/ ;
						$otherpnum2 =~ s/^7/P/ ;
						$otherpnum2 =~ s/^8/Q/ ;
						$otherpnum2 =~ s/^9/R/ ;
						# print "Changing to $otherpnum2 and retrying\n";
						$unit2=$unit{$otherpnum2} if exists $unit{$otherpnum2};
					} else { # change first char from letter to number 
						# print "$pnum2 not found.\n";
						$otherpnum2=$pnum2;
						$otherpnum2 =~ s/^J/1/ ;
						$otherpnum2 =~ s/^K/2/ ;
						$otherpnum2 =~ s/^L/3/ ;
						$otherpnum2 =~ s/^M/4/ ;
						$otherpnum2 =~ s/^N/5/ ;
						$otherpnum2 =~ s/^O/6/ ;
						$otherpnum2 =~ s/^P/7/ ;
						$otherpnum2 =~ s/^Q/8/ ;
						$otherpnum2 =~ s/^R/9/ ;
						# print "Changing to $otherpnum2 and retrying\n";
						$unit2=$unit{$otherpnum2} if exists $unit{$otherpnum2};
					}
					# since we're using commas as field separators, removed
					# embedded commas in names like Charles Baker, Jr
					$name1 =~ s/,//;
					$name2 =~ s/,//;
					print "Unit id unknown for player1, $name1, No $pnum1\n" if $unit1 eq "unk" ;
					print "Unit id unknown for player2, $name2, No $pnum2\n" if $unit2 eq "unk" ;
					print RESULTS477 
						"$name1,$name2,$Flt[$flt],$score_final,$pct,$unit1,$unit2\n"
							if ($unit1 ne "unk" and $unit1 == 477) or ($unit2 ne "unk" and $unit2 == 477) or 
							($unit1 eq "unk" and $unit2 eq "unk");

					print RESULTS479 
						"$name1,$name2,$Flt[$flt],$score_final,$pct,$unit1,$unit2\n"
							if ($unit1 ne "unk" and $unit1 == 479) or ($unit2 ne "unk" and $unit2 == 479) or
							($unit1 eq "unk" and $unit2 eq "unk");

					print RESULTS490 
						"$name1,$name2,$Flt[$flt],$score_final,$pct,$unit1,$unit2\n"
							if ($unit1 ne "unk" and $unit1 == 490) or ($unit2 ne "unk" and $unit2 == 490) or
							($unit1 eq "unk" and $unit2 eq "unk");
				}
			}
		}
	} # foreach $pair
#	print RESULTS "\n\n" ;

	# format the score line
	# convert $total_score to fp string
	$total_score    = sprintf "%8.2f", $total_score ;
	$total_handicap = sprintf "%8.2f", $total_handicap if $handicapped ;
	$total_unscaled = sprintf "%8.2f", $total_unscaled if $handicapped ;
	$Score_column++ if $Overall_flag and $nstrats > 1 ; # if overalls, score is pushed over 1 column, unless only 1 strat.  thanks.
	my	$totalscorepadding ;
	$totalscorepadding = " " x ($Score_column - 48 - length $total_score ) ;
	$totalscorepadding = " " x ($Score_column - 25 - length $total_score ) if $isindy ;
	if ( !$handicapped ) {
		$line = sprintf "\n                                          Totals%s%s", $totalscorepadding, $total_score if ! $isindy;
		$line = sprintf "\n                   Totals%s%s", $totalscorepadding, $total_score if $isindy;
	} else { 
		$line = sprintf "\n                                          Totals%s%s%s      %s", $totalscorepadding, $total_score, 
		  $total_handicap, $total_unscaled if ! $isindy;
		$line = sprintf "\n                   Totals%s%s%s      %s", $totalscorepadding, $total_score, 
		  $total_handicap, $total_unscaled if $isindy;
	}
	if ( $adjusted ) {
		$line .= (' ' x 9) . sprintf "%6.2f", $total_adjustment ;
	} else {
		$line .= (' ' x 7) ;
	}
#	print RESULTS $line ;
}
