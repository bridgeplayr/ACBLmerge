#!/usr/bin/perl -w
#
my $Copyright = "Copyright 2019 Richard Garvin, Firish SW LLC";
$Copyright = "Copyright 2020 Richard Garvin, Firish SW LLC";
$Copyright = "Copyright 2021 Richard Garvin, Firish SW LLC";
$Copyright = "Copyright 2022 Richard Garvin, Firish SW LLC";
$Copyright = "Copyright 2023 Richard Garvin, Firish SW LLC";
$Copyright = "Copyright 2024 Richard Garvin, Firish SW LLC";
$Copyright = "Copyright 2025 Richard Garvin, Firish SW LLC";
$Copyright = "Copyright 2026 Richard Garvin, Firish SW LLC";
#
# Create the LR results summary from an ACBLscor club event.  Decode the
# scorefile via ACBLgamedecode::decode which creates a comprehensive struct
# "$gm".
#
#	Multiple sections: this is a bit tricky.  The "event" array can have 1 or
#	more entries.  If there is more than 1 event, then the "events" are separate
#	(in that they are not combined and ranked together) despite the fact that
#	they might have played the same boards.  If the sections are combined, rated
#	the same, and ranked together, then each section will have its own 3-dim
#	entry in the array "combining_and_ranking", plus there is only 1 "event_id".
#
#	E.g. mentorship games: 
# "event_id" : 1,
# "combining_and_ranking" : [ [ [ "A" , "B" ] ] ],
#
# Compare this to, e.g. a 2 section game: one open, one limited, where each
# section is ranked separately.  The sections are treated as two separate
# 'events', and each has a unique "event_id":  
# "event_id" : 1,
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
# In the first multiple section event, the boards are expected to be the same
# so that the two sections can be ranked together, and listed together in the
# board-recap table.  There will be a header table for each section, with
# either a single list of players if Howell, or separate NS and EW player list
# if Mitchell - but in any case, there will be a player list and header for
# each section.  The distinction is important since we want 1 output file if
# the sections are ranked together, but 2 files if the sections are NOT ranked
# together.  If the sections are ranked together, there is an extra field in
# the header labeled 'RANK WITH>', whose value is a list of other sections to
# be ranked with the current section.  (So for a section B header, the 'RANK
# WITH>' is followed by the character 'A'.)
#

use strict;
use FindBin;
use lib $FindBin::Bin;

use Config;
use JSON::PP;
use ACBLgamedecode;
use Time::Local;

# Exit codes
my $EXIT_SUCCESS           =    0;
my $EXIT_FILE_DNE_OR_ZEROLEN_ERR = -1;
my $EXIT_FILE_ERR          =   -2;
my $EXIT_OUTFILE_ERR       =   -3;
my $EXIT_EVENT_NOT_KNOWN   =   -4;
my $EXIT_ERR_NOT_GAME_FILE = -257;

my $VERSTR = '4.6';
# version history
# 4.6    - 10/02/2026 Implement new 'special' game award formulas for
# 				 non-pigmented special games: 
# 				 if #bds <= 27, Awd = 0.04969 * sqrt(combined tables) * nBds
# 				 if #bds > 27,  Awd = 0.04790 * sqrt(combined tables) * nBds
#
# 4.5    - 03/29/2026 change EVENT CODE var type from 'u' to 's' for 
# 				 EVENT CODE "UO01"; 
# 			 - Change 
# 			 	 	test whether player with pnum $plyr has > 0 mps 
# 			 	 if ( $mp{$plyr}{0} > 0 ) {
#
# 			 	 	to     
#
# 				 	test whether $mp[$plyr][x] exists!
# 			 	 if ( $mp{$plyr}{0} ) {
#
# 4.4    - 10/16/2025 Add version at end of file
#
# 4.3    - 7/12/2025 Add Quals for Progressive Sectional games.  Corrected
# 				 the rating qualification for n/18 boost:  Club Masterpoint only
#
# 4.2    - 2/15/2024 Add award inflation factor n/18 for all games
#
# 4.1    - 11/30/2023 Add award inflation factor n/18 for club masterpoint games
# 				 Qualify this with $ispairs==1, rating=~/Club Masterpoint/, and num
# 				 bds played > 18 and max 'num bds played' = 27.
#
# 4.0    - 3/13/2023 Add many tournament features:
#
# 			DickJ obtained the BWS and score files from the HOV tournament.  Using
# 			/ACBLmerge/ACBLgamedump.pl on these files revealed how to add various
# 			features:
#
#  - new vars:
#     # replaces "DIR>" for tournaments
#     $city         = $gm->{'event'}[$e]{'city'} ; 
#
#   	$session_name = $gm->{'event'}[$e]{'session_name'} ;
#   	$session_num  = $gm->{'event'}[$e]{'session_num'} ;
#   	$nsessions    = $gm->{'event'}[$e]{'nsessions'} ;
#   	$final_session_flag = $gm->{'event'}[$e]{'final_session_flag'} ;
#
#   	# replaces "CLUB>" for tournaments
#   	$tournament   = $gm->{'event'}[$e]{'tournament'} ;
#
#   	$tournament_flag = $gm->{'event'}[$e]{'tournament_flag'} ;
#   	...
#   	$has_overall_rankings = $sctnhash{'has_overall_rankings'};
#
#     $is_barometer    = $sctnhash{'is_barometer'};
#     $is_web          = $sctnhash{'is_web'};
#   	...
#
# Changed 3 subroutines:
#
# - sub pair_header_table()
#    WAS:
#      if ( $rating =~ m/STAC/ ) {
#    IS:
#      if ( $rating =~ m/STAC/ or $rating =~ /Sectional/i ) {
#
#    Addition:
#    if ($director eq ' ') {$director = $city;} # for tournaments
#
#    WAS:
#      $movement_type eq 'Mitchell' ? $isbam ? 'B-A-M' : uc $movement_type : uc $movement_type;
#    IS:
#      $movement_type eq 'Mitchell' ? $is_web ? 'WEB'  : $isbam ? 'B-A-M'  : uc $movement_type 
#      																								 : uc $movement_type;
#
#    Addition:
#    if ($club eq ' ') {$club = $tournament;} # for tournaments
#    ...
#     ###########################################################################
#   	#           final session of a multi-session Tournament event             #
#   	#           Add Overall Score, Carry Over, Section score                  #
#   	if ($nsessions > 1 and $session_num == $nsessions) {                      #
#   			$line1 .=         ',-------------------------,-------' ;              #
#   			$line2 .=         '|           Overall       | Carry ' ;              #
#   			$line3 .= sprintf "|Rnk-%s|Rnk-%s|Rnk-%s| Total | Over  ", $Flt[1], $Flt[2], $Flt[3] ;
#   			$line4 .=         ' ----- ----- ----- ------- -------' ;              #
#   	} else {  
#   	...
#
#    Modification:
#    $line1,2,3,4 had added "\n" for each $nstrats case for the Award column;
#    For the first session of a muliple-session event, extra columns must be
#    added to $line1,2,3,4 for Next Session Table assignment, so the "\n" was
#    removed and added to the print RESULTS statements (should have done it
#    that way in the first place):
#    WAS: 
#      print RESULTS "$line1";
#      print RESULTS "$line2";
#      print RESULTS "$line3";
#      print RESULTS "$line4";
#    IS:
#      ###########################################################################
#    	 #            Tournament addition for multi-session event                  #
#    	 #                 Print Next Session Table assignment                     #
#    	 if ($nsessions > 1 and $session_num < $nsessions) {                       #
#    	 		$line1 .= "--------------,";                                           #
#    	 		$line2 .= " Next Session |";                                           #
#    	 		$line3 .= "Sect Table Dir|";                                           #
#    	 		$line4 .= "-------------- ";                                           #
#    	 }                                                                         #
#    	 #                                                                         #
#    	 ###########################################################################
#      print RESULTS "$line1\n";
#      print RESULTS "$line2\n";
#      print RESULTS "$line3\n";
#      print RESULTS "$line4\n";
#
#
# - sub pair_award()
#
#  Added:
#    my $total_carryoverscore = 0 ; # carry_over
#    my $total_sessionscore = 0 ;   # score_session
#    ...
#    $next_dir        = $pairhash{$pair_id}{'next_dir'} if $session_num < $nsessions;
#    $next_table      = $pairhash{$pair_id}{'next_table'} if $session_num < $nsessions;
#    $next_section    = $pairhash{$pair_id}{'next_section'} if $session_num < $nsessions;
#		 $score_session   = $pairhash{$pair_id}{'score_session'};
#		 $score_carryover = $pairhash{$pair_id}{'score_carryover'};
#    ...
#		 $total_carryoverscore += $score_carryover ; # keep a running total of the carryover score
#		 $total_sessionscore   += $score_session ; # keep a running total of the session score
#
#    Following the overall ranking (assuming 3 strats always), add final
#    total score ($score_final) and Carryover score ($score_carryover)
#
#    ###########################################################################
#    #           final session of a multi-session Tournament event             #
#    #           Add Overall Score, Carry Over, Section score                  #
#    if ($nsessions > 1 and $session_num == $nsessions) {                      #
#		    # Overall ranking for 3 strats
#				$line .= center ($ora,3) . '   '; # 5 char field -> ( 3 char string with  
#																					# 2 trailing spaces) + space delimiter
#				$line .= center ($orb,3) . '   '; # 5 char field 
#				$line .= center ($orc,3) . '   '; # 5 char field 
#			  $line .= (sprintf "%6.2f  %6.2f  ", $score_final, $score_carryover) ;  #
#	   }                                                                         #
#		 else { # not final session of a multi-session event
#	   ###########################################################################
#
#   Following the section ranking (again assuming 3 strats always), add final
#   session score ($score_session)
#
#   ###########################################################################
#   #           final session of a multi-session Tournament event             #
#	  #           Add Session score                                             #
#   if ($nsessions > 1 and $session_num == $nsessions) {                      #
#     $score_final = $score_session ; # substitute session score in the       #
#                                     # section score column                  #
#     $line .= (sprintf " %7.2f", $score_final) ;                             #	  
#   }                                                                         #
#	  ###########################################################################
#		# Section Score
#		else {
#
#   if the first session of a multiple-session event, then following the
#   awards, add a column designating the session table assignment
#
#	      #########                                                ##################
#	      #            Tournament addition for multi-session event:                 #
#	      #                 print next session table assignment                     #
#	      #########                                                ##################
#	      if ($nsessions > 1 and $session_num < $nsessions) {
#			    $next_dir = $next_dir eq 'E' ? 'E-W' : $next_dir eq 'N' ? 'N-S' : '' ;
#			    if ($next_table > 0) {
#			      $line .= sprintf "   %s - %2u - %s", $next_section, $next_table, $next_dir;
#          } else { # one session
#			      $line .= "   One Session" ;
#          }
#	      }
#
#   Addition to the "Totals" line:
#  	$total_carryoverscore = sprintf "%8.2f", $total_carryoverscore ;
#  	$total_sessionscore   = sprintf "%8.2f", $total_sessionscore ; 
#
#	###########################################################################
#	#           final session of a multi-session Tournament event             #
#	#           Add Overall Score, Carry Over, Section score                  #
#	if ($nsessions > 1 and $session_num == $nsessions) {
#		$line   = sprintf "                                          Totals                      %s%s                   %s", 
#		  $total_score, $total_carryoverscore, $total_sessionscore;
#	} else {
#   
#
# - sub team_header_table {
#   WAS:
#   	if ( $rating =~ m/STAC/ ) {
#   IS:
#   	if ( $rating =~ m/STAC/ or $rating =~ /Sectional/i ) {
#
#   addition:
# 	if ($director eq ' ') {$director = $city;} # for tournaments
# 	...
# 	if ($club eq ' ') {$club = $tournament;} # for tournaments
#   
#
#
# 3.2.10 - 1/1/2023 Heck of way to spend New Years Day.  
#
# 	Fixed results for a team with more than 4 players.  Test case provided by
# 	my friend Kevin K from a Capitol Manor game.  This code comprehends teams
# 	with more than 4 players - see sub team_award - where, for each team, I
# 	compose lines 1-4, then test $nplayers>4.  If true, I fill in info into
# 	$line5 & $line6 for player5 (and player6 if she exists.)  I simply forgot
# 	to print those extra lines.  I also forgot to add padding to line5 & 6
# 	similar to the other lines for Flt, Qual, Wins, Score, Rank... then print
# 	them.  However, it begged a bigger question for a 4 round team game where
# 	clearly not all players could play the same number of rounds, and could
# 	not contribute equally to the team's win total.  ACBLscore assigns
# 	separate awards to each player on the team, as well as a 'team' award.
# 	For teams with only 4 players, all the individual player awards are equal
# 	to the team award.  ("Awards" are divided into categories 'previous',
# 	'current', and 'total'.  I do not know the distinction.)  The big question
# 	is which award is assigned to each player.  Should each player get his/her
# 	individual award, or should they all get the (identical) team award?
#
# 	To answer that question, I looked at the awards posted on the ACBL Live
# 	For Clubs website for this game.  They assigned the same team award to
# 	each player.  But it begged the question whether each player actually
# 	earned the team award, of whether they earned their individual award.
# 	We'll just have to wait and see, I guess.
#
# 	I know that tournaments assign each player a unique award when there are
# 	more than 4 players on a team.  Club games might be different.
#
# 3.2.9 - 9/28/2022  Modify indy game table header line "PLAYER[S][>] ... to
# 				match ACBLscore's LR output more closely.
#
# 3.2.8 - 5/19/2022  Homestyle pairs games still not right.  For Victory-point
# 				scored games, "score" is victory-points, stored in "score_session" as well
# 				as "score_final".  (For multi-session team games, these two variables have
# 				meaning, but for a home-style, single session game, they are redundant.)
# 				Wins is stored in "score_unscaled".  For home-style VP games, print the
# 				match table if it exists, but there is no need to traverse the match-results
# 				to sum the wins or the VPs.  The IMPs aren't shown anywhere, so forget them
# 				for VP-scored HomeStyle games.  Therefore test the event_scoring method
# 				before deciding which item to put under the "Score" column: wins or VPs.
# 				(So far we have never run a team game with total Imp scoring.  We'll have to
# 				burn that bridge when we come to it, I guess.)
#
# 3.2.7 - 4/9/2022  Homestyle pairs games were pretty messed up.  In the
# 				results table, "Score" could mean many things: #wins, #IMPs, #VPs.
# 				Victory-Point-scored games calculated wins incorrectly.  Wins must be summed
# 				round-by-round like any VP team game, unless the match table is absent.  If
# 				no match table, wins is stored in the entry hash in "score_unscaled", (of
# 				course.)  In that case, "score_final" contains the VPs.  Even if you got that
# 				right, it wouldn't display in the results because wins was written to
# 				$line3, which is not printed for HStyle pairs.  (HStyle pairs prints only
# 				the 1st two lines of results since there are only 2 players on each "team",
# 				so no need for $line3 and $line4 which listed the 3rd and 4th players on the
# 				team!)  This is a day-one problem.  Oops.  Fixed all that.  (HStyle strats
# 				were also fixed, although I question the value of assigning 3 strats for 4
# 				pairs.)
#
# 3.2.6 - 11/23/2021 In sub print_board_results, when NScore=-EWscore,
# 				and when NSscore > 0 test failed, it was assumed that, since EWscore
# 				must be > 0, then print the EW score.  This failed on a pass out, when
# 				both were zero.  Solution was to add an extra test whether EWscore>0,
# 				which if failing, THEN, fell through to the "PASS" case.
#
# WAS:
# elsif ( $NSscore == -$EWscore ) { # print only the positive score, either 
#                                   # EW or NS, not both 
# if ( $NSscore > 0 ) { # print only the positive score, either EW or NS, 
#                       # not both
#		$line{$Sctn_NSpair} =   sprintf "%5d        ", $NSscore ;
#	} else {
#		$line{$Sctn_NSpair} =   sprintf "      %5d  ", $EWscore ;
#	}
#	}
#
# IS:
# elsif ( $NSscore == -$EWscore ) { # print only the positive score, either EW or NS, not both
#		if ( $NSscore > 0 ) { # print only the positive score, either EW or NS, not both
#			$line{$Sctn_NSpair} =   sprintf "%5d        ", $NSscore ;
#		} elsif ($EWscore > 0 ) {
#			$line{$Sctn_NSpair} =   sprintf "      %5d  ", $EWscore ;
#		} else { # must both == 0 - pass out
#			$line{$Sctn_NSpair} =   sprintf "    PASS     ";
#		}
#	}
#
# 3.2.5 - 7/10/2021 Modified sub print_board_results for pair game where
# 				a certain director assigned scores of AVE+ and NP.  How can that be?
# 				The director has confused scores with matchpts, I think.  However, I 
# 				think an EDMOV cmnd was also used which created an extra nonsense score
# 				array for a non-existent pairing.  This screwed things royally.
# 			- Also added more ERR_EXIT codes.
# 			- A review of a thousand or so old gamefiles uncovered severall oddball
# 				cases.  Here's the list:
# 					Initialize the @mp array with zeroes for a "NO MASTERPOINT" game.
# 					(What's the point?)
# 					Add existence check for $club and $clubnum, $director.
# 					Add verify existence of at two sections before checking cararef[0][0].
# 					Add existence check for 'score_adjustment'.
# 					Add existence check for 'overall_rank_low' for Overall_flag.
# 					Ignore NSpair and EWpair > highest_pairnum.  (huh?)
# 					Added printing of both NSscore AS WELL AS EWscore in case where they
# 						are not complementary.  See first sentence above.
# 					Format change for odd case with missing scores where Pct =0 for
# 						everyone - another artifact of the manually scored game.
# 					Handle odd case where strat B player has only rank[0] array, and
# 						NOT rank[1] array.  Go figger.
# 					Add existence check for each element of @mp array in print routine.
# 			- Whew!
#
# 3.2.4 - 2/17/2019 Changed team game results for odd game setup where matches
# 				are made manually, so that ACBLscore knows only the final score - no
# 				match scores known.  In this case, #wins is stored in
# 				'score_unscaled', but team score, which is affected by
# 				winning/losing ties, is stored in 'score_final' in team hash.
# 				Thanks to Kevin K for finding test case.
#
# 3.2.3 - 2/17/2019 Changed team game results for odd scoring combinations
#   			Suppress match table when matches are not found.
#   			Suppress Flt (Strat) when everyone is in the same strat (nstrats=1)
#   			Suppress listing wins when a single VP score is entered (one-round
#   				final scoring)
#
# 3.2.2 - 1/31/2019 Changed output file destination to the same path as the
# 				input file 
# 			- Added Firish SW LLC copyright
#
# 3.2.1 - 1/8/2019 Fixed bad file name - sometimes an extra space.
#
# 3.2.0 - 5/19/2018 Created an enhanced indy movement summary, showing 
# 				all players for each round, instead of the default, which is to 
# 				show only the results for N and W!  No mention of S and E!!  
#
# WAS:
#   SCORES      MATCHPOINTS   NAMES
#  N-S   E-W    N-S    E-W
#  420          0.50   0.50 5-Larson- vs 3-Harms-
#  420          0.50   0.50 8-Larson- vs 6-Dunfield-
#
# IS:
#    SCORES      MATCHPOINTS   NAMES
#  N-S   E-W    N-S    E-W
#  420          0.50   0.50 5-Larson-7-Evans vs 3-Harms-4-Peery
#  420          0.50   0.50 8-Larson-1-Peterson vs 6-Dunfield-2-Alexander 
#
# 3.1.0 - 4/29/2018 Corrected some formatting for indy movement with overalls. Added
# 				comprehensive list of events, taken from wScore.exe strings by Matthew
# 				Kidd who added it to ACBLgamedecode.pm, and I put it in here.  Hope
# 				it's right!
#
# 3.0.5 - 4/16/2018 Added "Longest Day" event/rating
#
# 3.0.4 - 9/13/2016 Modified fouled board handling to print the 'foul group'
# 				following the 'F' in the score for a fouled score, but only if the
# 				fg>1. 

# 3.0.3 - 9/1/2016 Added "NE" in the pairs results table for pairs who don't 
# 				qualify for certain point awards depending on the value of the var 
# 				"eligibility" in the pair struct.  A pair is eligible for full award if the 
# 				value is 0.  So far, the only non-zero values are 2 and 10.  The value of 10 
# 				occurs in a limited game where a pair is ineligible for any point award, and 
# 				the value 2 restricts a pair to section-only award, and eliminates any 
# 				overall award.  This happens in a STaC game where the director plays.
#
# 3.0.2 - 11/20/2015 Corrected many arguments of 'keys' which must be a hash, 
# 				requiring '%', not '$'
#
# 3.0.1 - 4/17/2018 Corrected epoch time calculation for modification date-
# 				time display added use Time::Local for the epoch time calculations
#
# 3.0.0 - 8/6/2015 Added home style pairs game; BAM; individual event;
#
# 2.1.0 - Added score adjustments; more format corrections 
#
# 1.1.0 - Added team handling; added handicapped pairs; corrected formatting 
# 				in sub pair_results for tied results in 2 section game with overalls

# 1.0.2 - Reorganized event loop and sub print_board_results for combined 
# 				ranking results.

# 1.0.1 - Added path name stripping of input file, and explicit path for
# 				output file.  Changed format for board scores from " %-4u" to "%5d"

# 1.0 -		initial release

my ($scorefile, $ofname) ;

if (scalar(@ARGV) == 0) {
  (my $bname = $0) =~ s/.*[\\\/]//;

  print <<"DONE";
  
  Missing parameter

  Usage: \$ perl $bname <acblscore_file>

	acblscore_file : ACBLscore game filename.  Example: 150712.ACE

	Produces a textual output file that is identical to the report created 
	by ACBLscore using the Reports->Recap/Press > Screen/File (LR),
	option 8.  The output text file name(s) are derived from the input file
	name.  For example, for an evening game from July 12th, 2015, the
	input score file is 150712.ACE, and the results for section A are written
	to file 150712EA.TXT in the same folder as the score file.  (In the 
	filename, E designates an Evening game, and A designates results for 
	section A.)  
	If there is more than one section in the event, the program decides 
	whether to combine the scores into a combined score result in one file, 
	named, for example, 150712EAB.TXT, or whether to create two separate 
	results files, named, for example, 150712EA.TXT plus 150712EB.TXT.  
	The decision is determined by the director's game setup.

DONE
  print STDERR "$bname version $VERSTR\n$Copyright\n";
	exit ($EXIT_SUCCESS);

}

$scorefile = $ARGV[0]  ;

if ( not -s $scorefile ) {
	warn "Invalid scorefile: $scorefile does not exist or is zero length";
	exit ($EXIT_FILE_DNE_OR_ZEROLEN_ERR);
}

my ($err, $gm) ;
my @Flt ; # A, B, C normally
my ($flt, $name1, $name2, $name3, $name4, $flt1pairs, $flt2pairs, $flt3pairs);
my ($yyyy, $mm, $dd) ;
# added updated list from ACBLgamedecode.pm, from new version of ACBLscor
my @rating_list = ('No Masterpoints', 'Club Masterpoint', 'Club Championship', 
  'Charity Club Championship', 'Unit Championship', 'Sectional', 'Regional',
  'Club International Fund', 'Club Membership', 'GNT / NAP', 
	'CNTC / COPC / CWTC', 'Other Fundraiser', 'Upgraded Club Championship', 
	'National', 'STAC', 'Bridge Plus', 'Club MPs for recording',
  'Progressive Sectional', 'Unit Charity Game', 'Unit Extended Team Game', 
	'NAP Club Level', 'NAP Unit Level', 'GNT Club Level', 'GNT Unit Level', 
	'ACBL Wide Charity', 'ACBL Wide International Fund', 'District Charity', 
	'Canada Wide Olympiad', 'World Wide Instant Matchpoints',
  'ACBL Wide Instant Matchpoints', 'Junior Fund', 'Member / Guest', 
	'ACBL Wide Senior', 'COPC Club Level', 'CNTC Master/Non Master', 
	'CNTC Club Level', 'CNTC Unit Level', 'CWTC', 'Canada Rookie/Master',
  'Inter-Club Championship', 'Unit Wide Championship', 
	'North American 49er Pairs', 'Super Club Championship', 'Club Appreciation', 
	'ACBL wide Charity (no hands)', 'ACBL wide Intl Fund (no hands)', 
	'Worldwide Simultaneous Charity', 'Pupil Game', 'Introductory Game', 
	'Club Appreciation Team', 'NABC Fund Raiser', 'GNT Fund Raiser',
  'CNTC Fund Raiser', 'ACBL/District Rankings', 'ACBL Bridge Week', 
	'Club Education Foundation', 'Unit Junior Fund', 'Unit Education Fund', 
	'District International Fund', 'District Junior Fund', 
	'District Education Foundation', 'CBF Simultaneous Pairs',
  'Grass Roots Fund', 'Unit Grass Roots Fund', 'District Gass Roots Fund', 
	'Alzheimer Fund', 'Silver Linings Week', 'Club Appreciation Week', 
	'Stardust Week', 'Education Foundation Game', 'Charity Week', 
	'Online NAP', 'Online Grass Roots', 'Online International Fund', 
	'Online Junior Fund', 'Special NABC Fundraising', 'Online Popup', 
	'Online Double Black', 'Online Club Rating Point' 
);

# (
#  0 'No Masterpoints', 
#  1 'Club Masterpoint', 
#  2 'Club Championship', 
#  3 'Charity Club Championship', 
#  4 'Unit Championship', 
#  5 'Sectional', 
#  6 'Regional',
#  7 'Club International Fund',
#  8 'Club Membership', 
#  9 undef, 
# 10 undef, 
# 11 undef, 
# 12 'Upgraded Club Championship',
# 13 undef,
# 14 'STAC', 
# 15 'National', 
# 16 'Bridge Plus', 
# 17 'Progressive Sectional',
# 18 'Unit Charity Game',
# 19 'Unit Extended Team Game',
# 20 'NAP Club Level',
# 21 'NAP Unit Level',
# 22 'GNT Club Level',
# 23 'GNT Unit Level',
# 24 'ACBL Wide Charity',
# 25 'ACBL Wide International Fund', 
# 26 undef, 
# 27 'Canada Wide Olympiad', 
# 28 'World Wide Instant Matchpoints',
# 29 'ACBL Wide Instant Matchpoints',
# 30 'Junior Fund',
# 31 undef,
# 32 'ACBL Wide Senior',
# 33 'COPC Club Level', 
# 34 'CNTC Master/Non Master',
# 35 'CNTC Club Level',
# 36 'CNTC Unit Level',
# 37 'CWTC',
# 38 'Canada Rookie/Master',
# 39 'Inter-Club Championship',
# 40 'Unit Wide Championship',
# 41 undef,
# 42 undef,
# 43 'Club Appreciation',
# 44 undef,
# 45 undef,
# 46 undef,
# 47 undef, 
# 48 undef,
# 49 'Club Appreciation Team',
# 50 'NABC Fund Raiser',
# 51 'GNT Fund Raiser', 
# 52 'CNTC Fund Raiser',
# 53 undef,
# 54 undef,
# 55 'Club Education Foundation',  
# 56 'Unit International Fund',
# 57 'Club Membership',
# 58 'Unit Education Fund',
# 59 undef,
# 60 undef,
# 61 undef,
# 62 undef,
# 63 'Grass Roots Fund',
# 64 undef,
# 65 undef,
# 66 'Alzheimer Fund',
# ---------   ONLINE RATINGS BEGIN HERE  ------------
# 67 'Silver Linings Week',
# 68 'Club Appreciation Week',
# 69 'Stardust Week',
# 70 'Online Education Foundation Game',
# 71 undef,
# 72 'Charity Week',
# 73 'Online NAP',
# 74 'Online Grass Roots',
# 75 'Online International Fund',
# 76 undef,
# 77 'Online Junior Fund',
# 78 'Special NABC Fundraising',
# 79 undef,
# 80 undef,
# 81 'Online Popup',
# 82 undef,
# 83 'Online Double Black',
# 84 undef,
# 85 undef,
# 86 undef,
# 87 'Online Club Rating Point' 

my (@event_list, $emts, $smts, $mts, $rating, $rating_id, $Qual, $event,
	$event_name, $session_name, $cararef, $combined_sectsaref, $section_letter,
	$director, @mpt_factor, $section, $sanction, $event_code, @sections, $date,
	$club_num, $club, $slash_date, $time, $direction, $movement_type,
	$maximum_score, $board_top, @strat, $Overall_flag, $unit, $icc,
	$handicapped, @stratlim, $nstrats, $MP_LIMITS, $pigpttype, @mpcolors,
	$is_howell, $is_web, $is_barometer, $Score_column, $highest_pairnum,
	$has_overall_rankings, $next_dir, $next_table, $next_section, @topkeyslist,
	%sctnhash, %pairhash, $pct, $eligible, $ranking_together, $event_type,
	$event_type_id, $event_scoring, $event_scoring_id, $rounds,
	$boards_per_round, %teamhash, $nteams, $header_length, %matchhash,
	$have_matches, $score_final, $score_carryover, $score_session,
	$score_handicap, $score_adjustment, $adjusted, $ishomestyle, $isteams,
	$ispairs, $isbam, $isindy, $OfileIsOpen, @mp, @pg, $reason, $sra, $srb,
	$src, $ora, $orb, $orc, $qa, $qb, $qc, $tournament, $tournament_flag,
	$final_session_flag, $session_num, $nsessions, $city );

  ($err, $gm) = ACBLgamedecode::decode($scorefile, undef, undef);

  if ($err == -257) {
    warn "Not an ACBLscore game file: $scorefile";
		exit ($EXIT_ERR_NOT_GAME_FILE);
  } elsif ($err == -2 ) {
    warn "Error opening game file: $scorefile";
		exit ($EXIT_FILE_ERR);
  } 

@mp = 0,0,0 ; # Initialize for case of NO MASTERPOINT game

$OfileIsOpen = 0 ; # clumsy way to decide whether an fopen has occurred.
$isteams = 0 ;
$ishomestyle = 0;
$ispairs = 0;
$isbam = 0;
$isindy = 0;
my $nevents=scalar @{ $gm->{'event'} };
for my $e (0 .. $nevents-1) {
	$event 				= $e ; # strange case where $e is not global
	$date         = $gm->{'event'}[$e]{'date'} ;
		# when rating = "Sectional" & rating_id = 5;
	if (exists $gm->{'event'}[$e]{'club'}) {
		$club       = $gm->{'event'}[$e]{'club'} ;
	} else {
		$club       = ' ';
	}
		# when rating = "Sectional" & rating_id = 5;
	if (exists $gm->{'event'}[$e]{'club_num'}) {
		$club_num   = $gm->{'event'}[$e]{'club_num'};
	} else {
		$club_num   = '0';
	}
	$event_name   = $gm->{'event'}[$e]{'event_name'} ;
	$city         = $gm->{'event'}[$e]{'city'} ; # replaces "DIR>" for tournaments
	$session_name = $gm->{'event'}[$e]{'session_name'} ;
	$session_num  = $gm->{'event'}[$e]{'session_num'} ;
	$nsessions    = $gm->{'event'}[$e]{'nsessions'} ;
	$final_session_flag = $gm->{'event'}[$e]{'final_session_flag'} ;
	$tournament   = $gm->{'event'}[$e]{'tournament'} ; # replaces "CLUB>" for tournaments
	$tournament_flag = $gm->{'event'}[$e]{'tournament_flag'} ;
	$cararef      = $gm->{'event'}[$e]{'combining_and_ranking'} ;
	$nstrats      = $gm->{'event'}[$e]{'nstrats'} ;
	$rating       = $gm->{'event'}[$e]{'rating'} ;
	$rating_id    = $gm->{'event'}[$e]{'rating_id'} ; # usually redundant info

		# when rating = "Sectional" & rating_id = 5;
	if (exists $gm->{'event'}[$e]{'director'}) {
		$director   = $gm->{'event'}[$e]{'director'} ;
	} else {
		$director   = ' ';
	}
	$sanction     = $gm->{'event'}[$e]{'sanction'} ;
	$event_code   = $gm->{'event'}[$e]{'event_code'} ;
	$event_type   = $gm->{'event'}[$e]{'event_type'} ; 
# switch to event_type_id instead of the string event_type -- ver 3.2.7
	# 0 -> Pairs, 					 1 -> Teams, 2 -> Individual, 
	# 3 -> Home Style Pairs, 4 -> BAM, 	 5 -> Series Winner
	$event_type_id= $gm->{'event'}[$e]{'event_type_id'} ; 
	$handicapped  = $gm->{'event'}[$e]{'handicap_type'} ;
	$emts         = $gm->{'event'}[$e]{'modification_timestamp'} ;

	# list of all sections in this event
	@sections          = (sort alpha keys %{ $gm->{'event'}[$e]{'section'} }) ; 

	# if more than 1 section, determine combining and ranking
	if (scalar(@sections) > 1) {
		$combined_sectsaref = $cararef->[0]->[0] ; # ref to inner-most array, which 
																							 # is the list of combined sections 

		# flag indicating we are combining AND ranking more than 1 section 
		$ranking_together  = scalar @{$combined_sectsaref} > 1 ; 
	} else {
		$ranking_together  = 0;
	}

	if ( not defined $rating ) { $rating = "" } ; # in case a new rating sprang 
																							  # into existence unbeknownst to 
																								# ACBLSCOR

	#	$Qual = ($rating =~ /NAP/ or $rating =~ /GNT Club/ ) ; # true/false
	# Added in RG4.3 for Progressive Sectional Qualifer games
	$Qual = ($rating =~ /NAP/ or 
					 $rating =~ /GNT Club/ or 
					 $rating =~ /Progressive Sectional/ ) ; 
	# but no qual if limited game
	$Qual = 0 if $gm->{'event'}[$e]{'strat'}[0]{'max_mp'}>0 and 
	             $gm->{'event'}[$e]{'strat'}[0]{'max_mp'} < 300 ; 

	# Initialize Overall_flag=0 for the event, but not each section.  If
	# Overalls are shown for any section in the event, then all sections must
	# show it.  Dumb.  So initialize for the event, but don't reset the flag for
	# each section.
	$Overall_flag = 0; 

	$unit   = ($rating =~ /Unit Championship/ or 
						 $rating =~ /Unit Charity/) ; # true/false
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
	$MP_LIMITS = $gm->{'event'}[$e]{'strat'}[0]{'max_mp'} == 0 ? 
							 'None' :
							 $gm->{'event'}[$e]{'strat'}[0]{'max_mp'} ; 

	# traverse the strat struct to create the string following 'MP LIMITS>' plus 
	# create array @mpcolors containing the pigmented point type(s)
	foreach my $st (0..$nstrats-1) {
		$strat[$st]      = $gm->{'event'}[$e]{'strat'}[$st] if $gm->{'event'}[$e]{'strat'}[$st]; 
			# use of defined here is deprecated
		$stratlim[$st] = $strat[$st]{'max_mp'} == '0'   ? 'None' : $strat[$st]{'max_mp'};
		$stratlim[$st] = $strat[$st]{'max_mp'} == '301' ? 'NLM'  : $strat[$st]{'max_mp'}; 
			# subst NLM for '301'
		$Flt[$st+1]      = $strat[$st]{'letter'} ;
		$MP_LIMITS      .= '/' . "$stratlim[$st]" if $st > 0 ;
		$mpt_factor[$st] = $strat[$st]{'mpt_factor'} ; 

		# should create double array for mpcolors, one level for the strat, the
		# inner level for the color; but each strat is expected to have the same
		# color breakdown, so no need for that extra level - but wait!  an inst
		# mtchpt game offers gold - but only for section award in top strat.  So
		# don't search 'overall' for colors, instead, search 'section'!

		foreach $pigpttype (0..scalar @{
			$strat[$st]{'pigmentation_breakdown'}{'section'} }-1 ) { # 0, 1, 2 if inst matchpt
			$mpcolors[$pigpttype] = $strat[$st]{'pigmentation_breakdown'}{'section'}[$pigpttype]{'type'};
			# mpcolors[0] = 'R' or 'G'
			# mpcolors[1] = 'B' or 'R' and mpcolors[2] = 'B'
		}	
	}
	# if Club Masterpoint, or Club Championship, append the mpt_factor for each
	# strat (100%, 80%, 70% Open)

	if ( $rating =~ m/^Club Ma/i or $rating =~ m/^Club Ch/i or $rating =~
		m/Inter Club/i ) {
		if ($nstrats == 1 ) {
			if ( $mpt_factor[0] == 1 ) {
				$rating .= ' (Open)' ; # 1 section unlimited game
			} else {
				$rating .= sprintf " (%u%% Open)", 
													100*$mpt_factor[0] ; # 1 sect limited game
			}
		} elsif ($nstrats == 2 ) {
			$rating .= sprintf " (%u%%, %u%% Open)", 
													100*$mpt_factor[0], 100*$mpt_factor[1] ;
		} elsif ($nstrats == 3 ) {
			$rating .= sprintf " (%u%%, %u%%, %u%% Open)", 
													100*$mpt_factor[0], 100*$mpt_factor[1], 100*$mpt_factor[2] ;
		}
		$rating .= sprintf ", CLUB>%s", $club_num if ( $rating =~ m/Inter / ) ;
	} elsif ( $rating =~ m/STAC/ ) {
		$rating = sprintf "%s, CLUB>%s", $rating, $club_num ;
	} elsif ( $rating eq "" ) { # a null string can occur when the version of ACBLscore 
															# is unaware of a new rating e.g. the event "The
															# Longest Day" designed for the new charity:
															# "Alzheimer Fund"
		$rating = $rating_list[$rating_id] if defined $rating_list[$rating_id];
	}

		$event_scoring 		= $gm->{'event'}[$e]{'event_scoring'} ;
		$event_scoring 		=~ s/Victory Points/VICTORY POINT/ ; # picky picky
		$event_scoring 		=~ s/Win\/Loss/WIN-LOSS/ ; # picky picky
		$event_scoring_id = $gm->{'event'}[$e]{'event_scoring_id'} ;
		# 0 ->  Matchpoints
		# 1 ->  IMPs with computed datum
		# 2 ->  Average IMPs
		# 3 ->  Total IMPs
		# 4 ->  Instant Matchpoints
		# 5 ->  BAM Teams
		# 6 ->  Win/Loss
		# 7 ->  Victory Points
		# 8 ->  Knockout
		# 10 -> Series Winners
		# 16 -> BAM Matchpoints
		# 18 -> Compact KO

		# 'section' hash values are usually 'A', 'B', ...  , but if more than
		# section in this event, check if car; if not car, then open a new file for
		# each section.  This huge struct contains the 'entry' (players) and 'board'
		# (boards) structs
	foreach my $s ( @sections) { # $s = A, B ...
		$section = $s ;
		%sctnhash = %{ $gm->{'event'}[$e]{'section'}{$section} };
		%pairhash = %{ $gm->{'event'}[$e]{'section'}{$section}{'entry'} };

		# build the output filename based on the scorefile name - e.g. 150703.ACM
		# produces 150703MA.txt (Morning Section A) 150501.ACE produces
		# 150501EAB.TXT (Evening Sections A&B combined and ranked together)
		# 150118.ACA produces 150118AA.TXT & 150118AB.TXT (Afternoon Sections A&B
		# combined but ranked separately)

		#	Changed in ver 3.2.2
		#	$scorefile =~ s/.*[\\\/]//;  # strip off the path, if provided
		#	$ofname = '\\ACBLSCOR\\GAMEFILE\\' . $scorefile ;

		$ofname = $scorefile ;
		$ofname =~ s/\s*//g ; # strip out any whitespace.  Thanks Bob.
		$ofname =~ s/\.AC//i ;
		if ( $ranking_together ) { # don't reopen the file
			$ofname .= join '', @$combined_sectsaref ;
			$ofname .= '.TXT' ;
			$ofname = uc $ofname ;
			if ( not $OfileIsOpen ) {
				if (! open(RESULTS, '>', $ofname)) {
  				warn "Unable to open/write: $ofname"; exit($EXIT_OUTFILE_ERR)
				}  
				$OfileIsOpen++ ;
			}
		} else { # not ranking together; open a new file for each section
			$ofname .= "$section" ;
			$ofname .= '.TXT' ;
			$ofname = uc $ofname ;

			if (! open(RESULTS, '>', $ofname)) {
  			warn "Unable to open/write: $ofname"; exit($EXIT_OUTFILE_ERR);
			}  
		}	

		$has_overall_rankings 
										 = $sctnhash{'has_overall_rankings'};
		$is_barometer    = $sctnhash{'is_barometer'};
		$is_web          = $sctnhash{'is_web'};
		$rounds          = $sctnhash{'rounds'};
		$section_letter  = $sctnhash{'letter'};
		$maximum_score   = $sctnhash{'maximum_score'};
		$smts          	 = $sctnhash{'modification_timestamp'} ; 
																	# 2015-07-03T18:27:02 e.g.

		my $etime        = substr($emts,11,5); # event mod time
		my $stime        = substr($smts,11,5); # section mod time
		my $eepochtime   = timelocal (0,substr($emts,14,2), substr($emts,11,2), 
						                        substr($emts,8,2),  substr($emts,5,2)-1, 
																		substr($emts,0,4)-1900) ; 
																		# sec,min,hr,days,mons,yrs
		my $sepochtime   = timelocal (0,substr($smts,14,2), substr($smts,11,2), 
						                        substr($smts,8,2),  substr($smts,5,2)-1, 
																		substr($smts,0,4)-1900) ;

		#	print "emts $emts, eepochtime=$eepochtime\n";
		#	print "smts $smts, sepochtime=$sepochtime\n";
		#	later (larger) gets printed.  maybe.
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

#		if ( $event_type eq 'Pairs' ) 
		if ( $event_type_id == 0 ) {
			$ispairs         = 1 ;
			$isteams         = 0 ;
			$ishomestyle     = 0 ;
			$isbam           = 0 ;
			$isindy          = 0 ;
			$movement_type   = $sctnhash{'movement_type'};
			$highest_pairnum = $sctnhash{'highest_pairnum'}; 
			$is_howell       = $sctnhash{'is_howell'};
			$board_top       = $sctnhash{'board_top'};

			# Tricky to identify pair numbers, since if Howell, entries are numeric
			# 1,2,3, ...  whereas, if Mitchell, entries are alpha 10E, 10N, 1E, 1N,
			# 2E, 2N, ...

			# if there is a score adjustment, the header structure and all pair/team
			# results must account for it.  There is no global flag to indicate it,
			# so you must traverse all entries and search for a non-zero
			# score_adjustment.

			for my $pr ( keys %pairhash ) {
				$adjusted += $pairhash{$pr}{'score_adjustment'} ;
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
			print RESULTS "\n" ; # blank line before printing board list

			if ( $ranking_together ) {
				&print_board_results ($section, @$combined_sectsaref) ;
			} else {
				my @single_section = ( $section ) ;
				&print_board_results ($section, @single_section) ;
			}

		# elsif ( $event_type eq 'Teams' ) 
		} elsif ( $event_type_id == 1 ) {
			$ispairs         = 0 ;
			$isteams         = 1 ;
			$ishomestyle     = 0 ;
			$isbam           = 0 ;
			$isindy          = 0 ;
			$nteams          = $sctnhash{'nteams'};
			$boards_per_round= $sctnhash{'boards_per_round'};

			%teamhash  = %{ $gm->{'event'}[$e]{'section'}{$section}{'entry'} };
			if ( exists       $gm->{'event'}[$e]{'section'}{$section}{'matches'} ) {
				%matchhash = %{ $gm->{'event'}[$e]{'section'}{$section}{'matches'} };
				$have_matches = 1 ;
			} else {
				$have_matches = 0 ;
			}
			&team_header_table ;
			&team_award ;
			&team_recap if $have_matches ; # no match table if single-score event
		# elsif ( $event_type eq 'BAM' ) 
		} elsif ( $event_type_id == 4 ) {
			$ispairs         = 0 ;
			$isteams         = 0 ;
			$ishomestyle     = 0 ;
			$isbam           = 1 ;
			$isindy          = 0 ;
			$nteams          = $sctnhash{'nteams'};
			$boards_per_round= $sctnhash{'boards_per_round'};
			$movement_type   = $sctnhash{'movement_type'};
			$is_howell       = $sctnhash{'is_howell'};
			$board_top       = $sctnhash{'board_top'};

			$highest_pairnum = $sctnhash{'highest_teamnum'}; 

			%teamhash  = %{ $gm->{'event'}[$e]{'section'}{$section}{'entry'} };
			$direction = 'N-S' ;
			&pair_header_table ($direction) ;

			$direction = '' ; # now pretend it's a Howell
			&pair_award ($direction) ;

			print RESULTS "\n" ; # blank line before printing board list

			if ( $ranking_together ) {
				&print_board_results ($section, @$combined_sectsaref) ;
			} else {
				my @single_section = ( $section ) ;
				&print_board_results ($section, @single_section) ;
			}

		# elsif ( $event_type eq 'Home Style Pairs' ) 
		} elsif ( $event_type_id == 3 ) {
			$ispairs         = 0 ;
			$isteams         = 0 ;
			$ishomestyle     = 1 ; # flag to bypass ranking, etc
			$isbam           = 0 ;
			$isindy          = 0 ;
			$nteams          = 4 ; # we already know this value $sctnhash{'nteams'};
			$boards_per_round= $sctnhash{'boards_per_round'};

			%teamhash    = %{ $gm->{'event'}[$e]{'section'}{$section}{'entry'} };
			if ( exists       $gm->{'event'}[$e]{'section'}{$section}{'matches'} ) {
				%matchhash = %{ $gm->{'event'}[$e]{'section'}{$section}{'matches'} };
				$have_matches = 1 ;
			} else {
				$have_matches = 0 ;
			}
			&team_header_table ;
			&team_award ;
			&team_recap if $have_matches ;
		# elsif ( $event_type eq 'Individual' ) 
		} elsif ( $event_type_id == 2 ) {
			$ispairs         = 0 ;
			$isteams         = 0 ;
			$ishomestyle     = 0 ;
			$isbam           = 0 ;
			$isindy          = 1 ;
			$movement_type   = $sctnhash{'movement_type'};
			$highest_pairnum = $sctnhash{'highest_pairnum'}; 
			$is_howell       = $sctnhash{'is_howell'};
			$board_top       = $sctnhash{'board_top'};
			$boards_per_round= $sctnhash{'boards_per_round'};

			# if there is a score adjustment, the header structure and all pair/team
			# results must account for it There is no global flag to indicate it, so
			# you must traverse all entries and search for a non-zero
			# score_adjustment.

			for my $pr ( keys %pairhash ) {
				$adjusted += $pairhash{$pr}{'score_adjustment'} 
					if $pairhash{$pr}{'score_adjustment'} != 0;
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
				&print_board_results ($section, @$combined_sectsaref) ;
			} else {
				my @single_section = ( $section ) ;
				&print_board_results ($section, @single_section) ;
			}
		} else {
			warn "rg.pl not designed for $event_type events";
			exit($EXIT_EVENT_NOT_KNOWN) ;
		}
	} # foreach $s section
	print RESULTS "\nReport Generator version $VERSTR";
	close RESULTS unless $ranking_together ; 
	# use a different file for each section in $gm->{'event'}[] array, unless ...

} # foreach $e event

exit($EXIT_SUCCESS);

#########
# assign flt1pairs, flt2pairs, flt3pairs for this direction and set
# Overall_flag
sub count_pairs {
	my $direction = $_[0] ; # NS or EW
	my $d         = substr ($direction, 0, 1) ;

	$flt1pairs = 0; $flt2pairs = 0; $flt3pairs = 0;
	# Rather tricky to count strat A pairs if Mitchell, because there could be
	# unequal pairs NS vs pairs EW.
	if ( $ranking_together ) { # ranked together
		foreach my $s (@$combined_sectsaref) {
			my %schash = %{ $gm->{'event'}[$event]{'section'}{$s} };
			my %plhash = %{ $gm->{'event'}[$event]{'section'}{$s}{'entry'} };
			my $thisectionhighest_pairnum = $isbam ?  $schash{'highest_teamnum'} : $schash{'highest_pairnum'}; 

			$flt1pairs += scalar ( keys %{ $gm->{'event'}[$event]{'section'}{$s}{'entry'} } );
		
			foreach my $pair (1..$thisectionhighest_pairnum) {
					# number + 'N' or 'E' (Mitchell) or '' (Howell)
				my $pair_id = $isbam ? "$pair" : "$pair" . "$d" ; 
				next if ( not exists $plhash{$pair_id} ) ; # skip over missing pairs
				$flt = $plhash{"$pair_id"}{'strat_num'}; # 1=A,2=B,3=C
				$flt2pairs++ if $flt >= 2 ; 
				$flt3pairs++ if $flt == 3 ; 
					#check only A strat ([0]) since it's always there
				$Overall_flag++ if $plhash{"$pair_id"}{'rank'}[0]{'overall_rank_low'} > 0 ; 
			}
		}
		if (not $is_howell) { # do next only for Mitchell
			$flt1pairs /= 2 ; # halve it (e.g. if 19 NS+EW pairs, halved is 9.5
			$flt1pairs = sprintf "%.0f", $flt1pairs+0.1 ; # then round to next 
																										# higher int - 10
		}
	} else { 
		# may be > 1 section, but not ranked together, so if Mitchell, count pairs
		# in each section and direction separately.  If unequal NS and EW pairs,
		# the number of A strat players is the greater of the NS or EW.  Just
		# count 'em all, and divide by two, round up, E.g. 10NS + 9EW = 10 strat A
		# (flight 1) pairs in each dir

		$flt1pairs = scalar ( keys %{ $gm->{'event'}[$event]{'section'}{$section}{'entry'} } );
		if (not $is_howell and not $isbam ) { # do next only for Mitchell
			$flt1pairs /= 2 ; # halve it (e.g. if 19 NS+EW pairs, halved is 9.5
			$flt1pairs = sprintf "%.0f", $flt1pairs+0.1 ; # then round to next higher int - 10
		}

		$highest_pairnum = $isbam ? $sctnhash{'highest_teamnum'} : $sctnhash{'highest_pairnum'}; 
		foreach my $pair (1..$highest_pairnum) {
				# number + 'N' or 'E' (Mitchell) or '' (Howell)
			my $pair_id = $isbam ? "$pair" : "$pair" . "$d" ; 
			next if ( not exists $pairhash{$pair_id} ) ; # skip over missing pairs
			$flt = $pairhash{$pair_id}{'strat_num'}; # 1=A,2=B,3=C
			$flt2pairs++ if $flt >= 2 ; 
			$flt3pairs++ if $flt == 3 ; 
			$Overall_flag++ if exists $pairhash{$pair_id}{'rank'}[0]{'overall_rank_low'} and
																$pairhash{$pair_id}{'rank'}[0]{'overall_rank_low'} > 0 ; 
			#check only A strat ([0]) since it's always there
#			print "searching for entry for pair $pair_id\n";
		}
	}
#	print "section $section $direction flt1pairs=$flt1pairs flt2pairs=$flt2pairs flt3pairs=$flt3pairs\n" ;
}

##############
# print the board results for this section, but include the results from the
# other sections if combining

sub print_board_results {
	# show the results of boards played in THIS section, combined with sections
	# in @section_list
	my $current_section = shift ; # remove first argument, the section letter
	my @section_list    = (@_) ;  # what remains is the list of sections to combine
	my @boardlist ;

	# hash of lines whose keys are Sctn_NSpair, with section letter prepended if
	# combining
	my %line ; 

	my %currschash = %{ $gm->{'event'}[$event]{'section'}{$current_section} };

	# get the boards for current section 
	my @tmpbdlist = ( sort numerically keys %{$currschash{'board'}} ) ;
	foreach my $b ( @tmpbdlist ) {
		# weed out boards with no results
		push @boardlist,  $b if exists $currschash{'board'}{$b}[0]->[0] ;
	}

	my %schash	= %{ $gm->{'event'}[$event]{'section'}{$current_section} }; # initialize 
	my %plhash  = %{ $gm->{'event'}[$event]{'section'}{$current_section}{'entry'} };
	my $highest_team_or_pairnum = $isbam ?  
		$schash{'highest_teamnum'} : 
		$schash{'highest_pairnum'}; 

	# my $highest_pairnum = $schash{'highest_pairnum'}; 
	my ($Wplayer, $Wlastname, $Nplayer, $Nlastname); # for indy only
	my ($Eplayer, $Elastname, $Splayer, $Slastname); # for indy only
	foreach my $bd ( sort numerically @boardlist ) {
#		$bd += 256 if not exists $schash{'board'}{$bd} ;   # can't find a board?  trying adding 256.  ugh.
		# if ranking_together, @section_list contains a list of all sections to be
		# ranked together
		foreach my $s ( @section_list ) {
			%schash = %{ $gm->{'event'}[$event]{'section'}{$s} }; # redefine these hashes 
			%plhash = %{ $gm->{'event'}[$event]{'section'}{$s}{'entry'} };
				# no board results in section $s
			next if not exists $schash{'board'}{$bd}[0]->[0] ; 
	 			# skip if board not played in section $s
			next if not exists $schash{'board'}{$bd} ;

			my @board_n_results_array = @{$schash{'board'}{$bd}} ;
			my $times_played = $#board_n_results_array ; # highest array index

			# $i indexes the results from this board THIS section; 
			# If combining, results from all pairs in all sections are 
			# included in $line, indexed by Sctn_NSpair_id 

			for (my $i=0; $i<=$times_played; $i++) {
				my $NSscore        = $schash{'board'}{$bd}[$i]->[3] ;
				next if $NSscore =~ /not played/i ; # why print if not played?
				next if $NSscore =~ /unknown/i ; # Bob P situation
				# gotta append 'N' to NS pairs and 'E' to EW pairs if Mitchell.
				# No need if Howell.
				my $NSpair         = $schash{'board'}{$bd}[$i]->[2] ;
				next if $NSpair > $highest_team_or_pairnum ; # snafus happen
				if ($isindy) {
					$Nplayer    = $schash{'board'}{$bd}[$i]->[2] ;
					$Wplayer    = $schash{'board'}{$bd}[$i]->[5] ;
					$Splayer    = $schash{'board'}{$bd}[$i]->[8] ;
					$Eplayer    = $schash{'board'}{$bd}[$i]->[11] ;
				}
				# prepend section letter if ranking together
				my $Sctn_NSpair    = $ranking_together ? "$s" . "$NSpair" : "$NSpair" ;
				my $NSpair_id      = $isbam ? "$NSpair" : "$NSpair" . 
					($movement_type =~ /Mitchell/i ? 'N' : '' );
				my $NSmtchp        = $schash{'board'}{$bd}[$i]->[4] ;
				my $EWpair         = $schash{'board'}{$bd}[$i]->[5] ;
				next if $EWpair > $highest_team_or_pairnum ; # snafus happen
				# prepend section letter if ranking together
				my $Sctn_EWpair    = $ranking_together ? "$s" . "$EWpair" : "$EWpair" ;
				my $EWpair_id      = $isbam ? "$EWpair" : "$EWpair" . 
					($movement_type =~ /Mitchell/i ? 'E' : '' );
				my $EWscore        = $schash{'board'}{$bd}[$i]->[6] ;
				# EWmtchpts is nonsense for BAM
				my $EWmtchp        = $isbam ? 'x.xx' : $schash{'board'}{$bd}[$i]->[7] ;
				my $NSlastnames    = $plhash{$NSpair_id}{'player'}[0]{'lname'} . '-' . 
															($isindy ? '' :
									  			   	$plhash{$NSpair_id}{'player'}[1]{'lname'}) ;
				my $EWlastnames    = $isbam ? 
                             $plhash{$EWpair_id}{'player'}[2]{'lname'} . '-' . 
									  			   $plhash{$EWpair_id}{'player'}[3]{'lname'} 
															:
                             $plhash{$EWpair_id}{'player'}[0]{'lname'} . '-' . 
														  ($isindy ? '' :
									  			   	$plhash{$EWpair_id}{'player'}[1]{'lname'});
				if ($isindy) {
					$Nlastname    = $plhash{$Nplayer}{'player'}[0]{'lname'} ;
					$Wlastname    = $plhash{$Wplayer}{'player'}[0]{'lname'} ;
					$Slastname    = $plhash{$Splayer}{'player'}[0]{'lname'} ;
					$Elastname    = $plhash{$Eplayer}{'player'}[0]{'lname'} ;
				}

				if ( $NSscore =~ /Av/i or $EWscore =~ /Av/i ) { # Ave, Ave+, Ave-
					# some special cases: 
          #   SCORES      MATCHPOINTS   NAMES
          #  N-S   E-W    N-S    E-W
          #  -130  AVE+   1.43   4.80 1-Aronoff-Barker vs 9-McKenzie-Allen  INCORRECT
          # -130   AVE+   1.43   4.80 1-Aronoff-Barker vs 9-McKenzie-Allen  CORRECT
          #  AVE+  130    4.80   6.57 7-Fell-Ong vs 10-Garvin-Neyhart
					#  AVE   AVE+   4.00   4.80 11-Schriner-Woodward vs 8-Smith-Smith 
					#       100F1   6.00   8.40 5-Burdick-Holzapfel vs 3-Boal-Aronoff
  				#	 140F1        7.20   7.20 6-Farmer-Farmer vs 5-Remily-Remily
  				#	 400F1        8.40   6.00 7-Neyhart-Johnson vs 7-Blascow-Rowe
					#  6, 4, 7, 'Late Play', 0, 3, 'Late Play', 0

					if ( $NSscore =~ /Av/i ) { # Ave, Ave+, Ave-
						$line{$Sctn_NSpair} = sprintf "  %-4s", uc $NSscore ;
					} else { # must be numeric
						$line{$Sctn_NSpair} = sprintf "%5d ", $NSscore ;
					}

					if ( $EWscore =~ /Av/i)  { # Ave, Ave+, Ave- 
						$line{$Sctn_NSpair} .= sprintf "  %-4s ", uc $EWscore ;
						# NP?? (how can NS have a score, but EW have NP?  Ask Bob
					} elsif ($EWscore =~ /not played/i) {
						$line{$Sctn_NSpair} .= sprintf "  %-4s ", "NP?";
					} else { # must be numeric
						$line{$Sctn_NSpair} .= sprintf "%5d  ", $EWscore ;
					}

				} elsif ( $NSscore =~ /late play/i ) { # late play = no play 
					next ;
				} elsif ( $NSscore =~ /F/ ) { 
					# fouled board score - mtchpts awarded from a limited sample, or
					# assigned fouled score; format 140F1, where the digit following F
					# is the group number, 1 of up to 7.
					my $fg = 1; # assume foul group #1 to start with.  
											# Replace with actual foul group identifier.
					$fg    = $1 if $NSscore =~ /F(\d*)/;
					my $NSscorewoF = $NSscore;
					$NSscorewoF =~ s/F\d*// ;
					my $EWscorewoF = $EWscore;
					$EWscorewoF =~ s/F\d*// ;
					if ( $NSscorewoF > 0 ) {
						$line{$Sctn_NSpair} = sprintf "%5dF", $NSscorewoF ; 
						$line{$Sctn_NSpair} .= $fg>1 ? "$fg      " : "       " ;
					} elsif ($EWscorewoF > 0 ) {
						$line{$Sctn_NSpair} = sprintf "      %5dF", $EWscorewoF;
						$line{$Sctn_NSpair} .= $fg>1 ? "$fg" : " " ;
					}

					# print only the positive score, either EW or NS, not both
				} elsif ( $NSscore == -$EWscore ) { 
				 	if ( $NSscore > 0 ) { 
						$line{$Sctn_NSpair} =   sprintf "%5d        ", $NSscore ;
					} elsif ($EWscore > 0 ) {
						$line{$Sctn_NSpair} =   sprintf "      %5d  ", $EWscore ;
					} else { # must both == 0 - pass out
						$line{$Sctn_NSpair} =   sprintf "    PASS     ";
					}
				} elsif ($NSscore == 0) { #pass
					$line{$Sctn_NSpair} =   sprintf "    PASS     ";
				} elsif ($NSscore != -$EWscore ) { # diff scores for NS and EW?  it happens.
					$line{$Sctn_NSpair} =   sprintf "%5d %5d  ", $NSscore, $EWscore ;
				}
				if (!$isindy) {
					$line{$Sctn_NSpair} .= sprintf "%6.2f %6.2f %s-%s vs %s-%s\n", 
						$NSmtchp, $EWmtchp, $Sctn_NSpair, $NSlastnames, $Sctn_EWpair, $EWlastnames if $ispairs;
					$line{$Sctn_NSpair} .= sprintf "%6.2f %6s %s-%s vs %s-%s\n", 
						$NSmtchp, $EWmtchp, $Sctn_NSpair, $NSlastnames, $Sctn_EWpair, $EWlastnames if $isbam;
				} else { # if isindy
					$line{$Sctn_NSpair} .= sprintf "%6.2f %6.2f %s-%s-%s-%s vs %s-%s-%s-%s\n", 
						$NSmtchp, $EWmtchp, $Nplayer, $Nlastname, $Splayer, $Slastname, 
																$Eplayer, $Elastname, $Wplayer, $Wlastname;
				}
			}
		}
		print RESULTS "\n";
		$bd = $bd - 256 if $bd > 256; # ugh
		print RESULTS " RESULTS OF BOARD $bd\n\n";
		print RESULTS "   SCORES      MATCHPOINTS   NAMES\n";
		print RESULTS "  N-S   E-W    N-S    E-W\n";
		if ( $ranking_together ) { # keys are alpha if ranking together, e.g. A8 vs A8
			foreach my $nspr ( sort alpha keys %line ) {
				print RESULTS $line{$nspr} ;
			}
		} else { # 8 vs 8
			foreach my $nspr ( sort numerically keys %line ) {
				print RESULTS $line{$nspr} ;
			}
		}
		print RESULTS '----------------------------------------------------------------------';
		print RESULTS "\n" unless $bd == $boardlist[-1] ; # omit cr if last board
		%line = (); # initialize
	}
}

sub numerically { $a <=> $b };

sub alpha { $a cmp $b };

sub center { # return a centered string from a string plus field width
             # exactly 2 arguments are required
	my $istring = $_[0] ;
	my $fw      = $_[1] ;
	my ($ostring, $leadingspaces, $trailingspaces) ;
	if ( length $istring > $fw ) {
			# if input string is longer than fw, truncate
		$ostring = substr ($istring, 0, $fw) ; 
	} else { 
			# if leading spaces ne trailing spaces, put extra space in trailing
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

	$line = sprintf "\nEVENT>%-25s|SESSION>%-13s|SECTION> %s", 
									$event_name, $session_name, $section_letter ;
	$line .= (sprintf " %3s", $direction) if $direction =~ m/\w-\w/ and !$isbam ;
	$line .= "\n" ;
	print RESULTS "$line" ;
	print RESULTS "------------------------,------ ------------,-------- --------------------------\n";
	if ( $rating =~ m/STAC/ or $rating =~ /Sectional/i ) {
		if ( $event_code ne '' ) {
			$line = sprintf "DATE>%-19s|SANCTION>%-10s| %10s %5s|EVENT CODE>%04s\n", 
											$date, $sanction, $slash_date, $time, $event_code;
		} else {
			$line = sprintf "DATE>%-19s|SANCTION>%-10s| %10s %5s\n", 
											$date, $sanction, $slash_date, $time;
		}
	} elsif ( ($unit or $icc or $rating =~ m/ACBL wide Charity/) and $sanction ne '' ) {
		$line = sprintf "DATE>%-19s|SANCTION>%-10s| %10s %5s\n", 
										$date, $sanction, $slash_date, $time;
	} else {
		$line = sprintf "DATE>%-19s|CLUB NO.>%-10u| %10s %5s\n", 
										$date, $club_num, $slash_date, $time;
	}
	print RESULTS "$line" ;
	print RESULTS "---------------------,-- ------------------- -------------,---------------------\n";
	if ($director eq ' ') {$director = $city;} # for tournaments
	# if ($is_web) {$movement_type = 'WEB';}
	if ( not $ranking_together ) {
		$line = sprintf "DIR> %-16s|RATING>%-29s|MOVEMENT>%s\n", 
										$director, $rating, 
					$movement_type eq 'Howell' ? 'ONE WINNER' : 
				  $movement_type eq 'Mitchell' ? $is_web ? 'WEB' : 
						$isbam ? 'B-A-M' : uc $movement_type : uc $movement_type;
	} else { # if more than 1 section, replace MOVEMENT> with RANK WITH>
		if ($section_letter eq $sections[0]) {
			$other_section = $sections[1] ;
		} elsif ($section_letter eq $sections[1]) {
			$other_section = $sections[0] ;
		} else {
			$other_section = '?' ; # hope we never get a 3-section game ...
		}
		$line = sprintf "DIR> %-16s|RATING>%-29s|RANK WITH>%s\n", 
										$director, $rating, $other_section;
	}
	print RESULTS "$line" ;
	print RESULTS "------------,-------- ,-------------------------,--------- ---------------------\n";
	if ($club eq ' ') {$club = $tournament;} # for tournaments
	$line = sprintf "AVE>%7.1f |TOP> %3u |MP LIMITS>%-15s|CLUB>%-25s\n", 
								$maximum_score/2, $board_top, $MP_LIMITS, $club;
	print RESULTS "$line" ;
	print RESULTS "------------ --------- ------------------------- -------------------------------\n";

	&count_pairs ($direction) ;
	my ($PAIRSINSTRATstring, $spacefill, $line1, $line2, $line3, $line4) ; 
	# omit 'A=' if only 1 strat 
	if ($isindy) {
		$PAIRSINSTRATstring  = $nstrats   > 1 ? "PLAYERS IN STRAT $Flt[1]=$flt1pairs" : 
																						sprintf "PLAYERS> %2d", $flt1pairs; 
		$PAIRSINSTRATstring .= $nstrats   > 1 ? "/$Flt[2]=$flt2pairs" : '';
		$PAIRSINSTRATstring .= $nstrats   > 2 ? "/$Flt[3]=$flt3pairs" : '';
		my $len = length $PAIRSINSTRATstring ;
		if ($len < 26) {
		  $spacefill = 26 - $len ;
			$PAIRSINSTRATstring .= ' ' x $spacefill ; # pad short line, then concat $line1 here
		}

		# print the part we worked so hard to form, then append the remainder of
		# this line, and create the next 3 lines

		$line1 = sprintf "%s", $PAIRSINSTRATstring ; # includes space padding to column 26
		$line1 .= "\n" . ' ' x 26 if $len > 25; # add cr + spaces if prev line too long
		$line2 =         '--------------------------';
		$line3 =         'No Name                   ';
		$line4 =         '--------------------------';
	} else { # not indy
		$PAIRSINSTRATstring  = $nstrats   > 1 ? "PAIRS IN STRAT $Flt[1]=$flt1pairs" : 
																		sprintf "PAIRS> %2d", $flt1pairs if $ispairs; 
		$PAIRSINSTRATstring  = $nstrats   > 1 ? "TEAMS IN STRAT $Flt[1]=$flt1pairs" : 
																		sprintf "TEAMS> %2d", $flt1pairs if $isbam; 
		$PAIRSINSTRATstring .= $nstrats   > 1 ?               "/$Flt[2]=$flt2pairs" : '';
		$PAIRSINSTRATstring .= $nstrats   > 2 ?               "/$Flt[3]=$flt3pairs" : '';
		$spacefill = 49 - length $PAIRSINSTRATstring ;
		$PAIRSINSTRATstring .= ' ' x $spacefill ;

		# print the part we worked so hard to form, then append the remainder of
		# this line, and create the next 3 lines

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
	###########################################################################
	#           final session of a multi-session Tournament event             #
	#           Add Overall Score, Carry Over, Section score                  #
	if ($nsessions > 1 and $session_num == $nsessions) {                      #
			$line1 .=         ',-------------------------,-------' ;              #
			$line2 .=         '|           Overall       | Carry ' ;              #
			$line3 .= sprintf "|Rnk-%s|Rnk-%s|Rnk-%s| Total | Over  ", $Flt[1], $Flt[2], $Flt[3] ;
			$line4 .=         ' ----- ----- ----- ------- -------' ;              #
	} else {                                                                  #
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
	}
	###########################################################################

	# Section ranking
	# Note the column of the 'S' in 'Score'.  This is where the 'Totals' value
	# goes. (%7.2f)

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
	# Inhibit Pct column for Indy game with manual scoring. Check for zero
	# pct scores for all players of Indy game.
	$pct=0;
	foreach my $pair (1..$highest_pairnum) {
		my $pair_id = "$pair" . "$d" ; # number + 'N' or 'E' (Mitchell) or '' (Howell)
		if ( exists $pairhash{$pair_id} ) { ; # skip over missing pairs
			$pct  += $pairhash{$pair_id}{'pct'};
		}
	}
	if ($pct > 0) {
		$line1 .= ',------';
		$line2 .= '|      ';
		$line3 .= '| Pct  ';
		$line4 .= ' ------';
	}
	# Score Adjustment?
		if ($adjusted) {
			$line1 .= ',--------';
			$line2 .= '|        ';
			$line3 .= '| Adjust ';
			$line4 .= ' --------';
		}
	# The End
	# Note the column of the 'F' in 'Final'.  This is where the award value
	# goes. (%6.2f) If there is more than one pigmented point-type, that award
	# is printed on the next line.  It would be nice if they lined up.

	if ($nstrats > 1 ) {
		if ($Overall_flag) {
			$line1 .= ",---------,";
			$line2 .= "|Final    |";
			$line3 .= "|Awards   |";
			$line4 .= " --------- ";
		} else {
			$line1 .= ",---------,";
			$line2 .= "|Section  |";
			$line3 .= "|Awards   |";
			$line4 .= " --------- ";
		}
	} else {
		if ($Overall_flag) {
			$line1 .= ",---------,";
			$line2 .= "|Final    |";
			$line3 .= "|Awards   |";
			$line4 .= " --------- ";
		} else {
			$line1 .= ",------,";
			$line2 .= "|Sect. |";
			$line3 .= "|Awards|";
			$line4 .= " ------ ";
		}
	}
	###########################################################################
	#            Tournament addition for multi-session event                  #
	#                 Print Next Session Table assignment                     #
	if ($nsessions > 1 and $session_num < $nsessions) {                       #
			$line1 .= "--------------,";                                          #
			$line2 .= " Next Session |";                                          #
			$line3 .= "Sect Table Dir|";                                          #
			$line4 .= "-------------- ";                                          #
	}                                                                         #
	#                                                                         #
	###########################################################################
	print RESULTS "$line1\n";
	print RESULTS "$line2\n";
	print RESULTS "$line3\n";
 	print RESULTS "$line4\n";
}

sub pair_award {

	my $d = substr($_[0],0,1) ;    # direction

	my $total_score = 0 ;          # score_final
	my $total_carryoverscore = 0 ; # carry_over
	my $total_sessionscore = 0 ;   # score_session
	my ($line, $line2, $line3) ;
	my $mppadding ;
	my $score_unscaled ;
	my $total_handicap ;
	my $total_unscaled ;

# hash %Clr defines a 3-character string for each 1-character pigmentation

		# G=Gold for pairs, Gld for teams
	my %Clr = ( 'R','Red', 'B','Blk', 'G','Gold', 'S','Sil' ) ; 
	my $total_adjustment = 0 ;

	# for calculation of total boards played for nbs/18 award boost
	my (@boardlist, $nbds) ;

	foreach my $pair (1..$highest_pairnum) {
		my $pair_id = "$pair" . "$d" ; # number + 'N' or 'E' (Mitchell) or '' (Howell)
		if ( not exists $pairhash{$pair_id} ) { ; # skip over missing pairs
			print RESULTS "\n" unless $pair == $highest_pairnum;
			next ;
		}
		
		$next_dir        = $pairhash{$pair_id}{'next_dir'} if $session_num < $nsessions;
	 	$next_table      = $pairhash{$pair_id}{'next_table'} if $session_num < $nsessions;
	 	$next_section    = $pairhash{$pair_id}{'next_section'} if $session_num < $nsessions;

		$pct             = $pairhash{$pair_id}{'pct'};

			# eligibility limited if > 0
		$eligible        = $pairhash{$pair_id}{'eligibility'}; 

		$score_session   = $pairhash{$pair_id}{'score_session'};
		$score_final     = $pairhash{$pair_id}{'score_final'};
		$score_unscaled  = $pairhash{$pair_id}{'score_unscaled'};
		$score_carryover = $pairhash{$pair_id}{'score_carryover'};
		$score_adjustment= $pairhash{$pair_id}{'score_adjustment'};
		$score_handicap  = $pairhash{$pair_id}{'score_handicap'};

			# occasional dummy player entry created; ignore it
		next if $pct == 0 and $score_final == 0; 
		$flt           = $pairhash{$pair_id}{'strat_num'};
		$name1         = $pairhash{$pair_id}{'player'}[0]{'fname'} .
	                  " $pairhash{$pair_id}{'player'}[0]{'lname'}";
		$name2         = $pairhash{$pair_id}{'player'}[1]{'fname'} .
	             	    " $pairhash{$pair_id}{'player'}[1]{'lname'}" unless $isindy ;
		$name3         = $pairhash{$pair_id}{'player'}[2]{'fname'} .
	                  " $pairhash{$pair_id}{'player'}[2]{'lname'}" if $isbam ;
		$name4         = $pairhash{$pair_id}{'player'}[3]{'fname'} .
	             	    " $pairhash{$pair_id}{'player'}[3]{'lname'}" if $isbam ;

			# running total of the final score
		$total_score          += $score_final ; 
			# running total of the carryover score
		$total_carryoverscore += $score_carryover ; 
			# running total of the session score
		$total_sessionscore   += $score_session ; 

		# assign MP award, plus its color and reason for this pair (team if isbam)
		foreach my $index (0 .. $#mpcolors) { # 0, 1, ...
			 	# win anything today?
			if ( exists $pairhash{$pair_id}{'award'} ) {
				if ( exists $pairhash{$pair_id}{'award'}{'total'}[$index] ) {
						# MP award amount
					$mp[$index]   = $pairhash{$pair_id}{'award'}{'total'}[$index]->[0] ; 
						# MP single letter color 
					$pg[$index]   = $pairhash{$pair_id}{'award'}{'total'}[$index]->[1] ; 
						# 'SA' or 'OB' etc.
					$reason       = $pairhash{$pair_id}{'award'}{'total'}[$index]->[2] ; 
				} else {
						# alas, no award, at least for this color
					$mp[$index] = 0 ; 
					$pg[$index] = '' ;
					$reason     = '' ;
				}
			} else {
					# alas, no award at all
				$mp[$index] = 0 ; 
				$pg[$index] = '' ;
				$reason     = '' ;
			}
		}

		if ($handicapped ) {
				# win anything today?
			if ( exists $pairhash{$pair_id}{'award'} ) { 
					# check for case of zero award after handicap
				if ( exists $pairhash{$pair_id}{'award'}{'total'}[1] ) { 
						# MP award amount
					$mp[1]   = $pairhash{$pair_id}{'award'}{'total'}[1]->[0] ; 
						# MP single letter color 
					$pg[1]   = $pairhash{$pair_id}{'award'}{'total'}[1]->[1] ; 
						# 'SA' or 'OB' etc.
					$reason  = $pairhash{$pair_id}{'award'}{'total'}[1]->[2] ; 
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
		# Strat A section rank, overall rank and possible qual Rank can include
		# ties - 1/2  or 3/5.  First # is _rank_low, second # is _rank_high

		my $sral = $pairhash{$pair_id}{'rank'}[0]{'section_rank_low'} ;
		my $srah = $pairhash{$pair_id}{'rank'}[0]{'section_rank_high'} ;
		$sra = $sral > 0 ? $sral : '.' ; # either a number or a dot
		$sra.= $srah > 0 ? "/$srah" : '' ; # tied?
		$sra = ' NE' if $eligible == 10 and $flt == 1 ;

		my $oral = $pairhash{$pair_id}{'rank'}[0]{'overall_rank_low'} ;
		my $orah = $pairhash{$pair_id}{'rank'}[0]{'overall_rank_high'} ;
		$ora = $oral > 0 ? $oral : '.' ;
		$ora.= $orah > 0 ? "/$orah" : '' ;
		$ora = 'NE ' if (($eligible == 2) or ($eligible == 10)) and $flt == 1 ;
		$qa = $pairhash{$pair_id}{'rank'}[0]{'qual_flag'} > 0 ? 'Q' : ' ';

		# Strat B section rank, overall rank and possible qual if this player is
		# in flight B or C, they are eligible for strat A ranking too

		if ( $flt > 1 ) { # flight B or C
			# handle odd case where strat B player has only rank[0] array, and
			# NOT rank[1] array.  Go figger.
			if (exists $pairhash{$pair_id}{'rank'}[1]) {
				my $srbl = $pairhash{$pair_id}{'rank'}[1]{'section_rank_low'} ;
				my $srbh = $pairhash{$pair_id}{'rank'}[1]{'section_rank_high'} ;
				$srb = $srbl > 0 ? $srbl : '.' ; # either a number or a dot
				$srb.= $srbh > 0 ? "/$srbh" : '' ; # tied?
				$srb = ' NE' if $eligible == 10 and $flt == 2 ;
				my $orbl = $pairhash{$pair_id}{'rank'}[1]{'overall_rank_low'} ;
				my $orbh = $pairhash{$pair_id}{'rank'}[1]{'overall_rank_high'} ;
				$orb = $orbl > 0 ? $orbl : '.' ;
				$orb.= $orbh > 0 ? "/$orbh" : '' ;
		  	$orb = 'NE ' if (($eligible == 2) or ($eligible == 10)) and $flt == 2 ;
				$qb = $pairhash{$pair_id}{'rank'}[1]{'qual_flag'} > 0 ? 'Q' : ' ';
			} else { $srb = $sra; $orb = $ora; $qb = $qa } # guessing here
		} else { $srb = $orb = '.' ; $qb = ' ' ; }

		# Strat C section rank, overall rank and possible qual if this player is
		# in flight C, they are eligible for strat A & B ranking too

		if ( $flt > 2 ) { # flight C only
			my $srcl = $pairhash{$pair_id}{'rank'}[2]{'section_rank_low'} ;
			my $srch = $pairhash{$pair_id}{'rank'}[2]{'section_rank_high'} ;
			$src = $srcl > 0 ? $srcl : '.' ; # either a number or a dot
			$src.= $srch > 0 ? "/$srch" : '' ; # tied?
			$src = ' NE' if $eligible == 10 and $flt == 3 ;
			my $orcl = $pairhash{$pair_id}{'rank'}[2]{'overall_rank_low'} ;
			my $orch = $pairhash{$pair_id}{'rank'}[2]{'overall_rank_high'} ;
			$orc = $orcl > 0 ? $orcl : '.' ;
			$orc.= $orch > 0 ? "/$orch" : '' ;
		  $orc = 'NE ' if (($eligible == 2) or ($eligible == 10)) and $flt == 3 ;
			$qc = $pairhash{$pair_id}{'rank'}[2]{'qual_flag'} > 0 ? 'Q' : ' ';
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

	  ###########################################################################
	  #           final session of a multi-session Tournament event             #
	  #           Add Overall Score, Carry Over, Section score                  #
	  if ($nsessions > 1 and $session_num == $nsessions) {                      #
		  # Overall ranking for 3 strats
			$line .= center ($ora,3) . '   '; # 5 char field - ( 3 char string with 2 trailing spaces) + space delimiter
			$line .= center ($orb,3) . '   '; # 5 char field 
			$line .= center ($orc,3) . '   '; # 5 char field 
		  $line .= (sprintf "%6.2f  %6.2f  ", $score_final, $score_carryover) ; #
	  }                                                                         #
	  ###########################################################################
		else { # not final session of a multi-session event

			# Overall ranking ? - 5 char field, centered under the n in Rnk if 2 or
			# 3 strats!!
			if ( $Overall_flag ) {
			  if ( $nstrats == 1) {
				  $ora = ' ' if $ora eq '.' ;
					 # 6 char field - ( 1 leading sp, 3 char string with 2 trailing
					 # spaces) + space delimiter
					 $line .= ' ' . center ($ora,3) . '   ';
			  } else {
					 # 5 char field - ( 3 char string with 2 trailing spaces) + space
					 # delimiter
					 $line .= center ($ora,3) . '   ';
			  }
			  if ( $nstrats > 1 ) { 
				  $line .= center($orb,3) . '  '; # 5 char field 
						# no trailing space if only 2 strats,
				  if ( $nstrats == 2 ) { 
					  $line .= '|' ; # if no more strats
				  } else {
					  $line .= ' ' ; # if strat C is next
				  }
			  }
			  if ( $nstrats > 2 ) { 
				  $line .= center($orc,3) . '  |'; # 5 char field + | delimiter
			  }
		  }
		}

			# Section ranking - centered under the - in Rnk-A if Overalls!!
			# Section ranking - centered under the k in Rnk-A if NOT Overalls!!
		if ( $handicapped ) {
				# rank after handicapping
			my $hsral = $pairhash{$pair_id}{'rank'}[0]{'section_rank_low'} ; 
				# rank after handicapping
			my $hsrah = $pairhash{$pair_id}{'rank'}[0]{'section_rank_high'} ;
			my $hsra  = $hsral > 0 ? $hsral : ' ' ; # either a number or a space
				 $hsra .= $hsrah > 0 ? "/$hsrah" : '' ; # tied?
 				# unscaled rank 
			my $usral = $pairhash{$pair_id}{'rank'}[1]{'section_rank_low'} ;
 				# unscaled rank 
			my $usrah = $pairhash{$pair_id}{'rank'}[1]{'section_rank_high'} ;
			my $usra  = $usral > 0 ? $usral : ' ' ; # either a number or a space
				 $usra .= $usrah > 0 ? "/$usrah" : '' ; # tied?

				# Section rank: 3 char rank field + 2 spaces, then single space
				# delimiter
			$line .= center ($hsra,3) . '   ' ;
			my $handicap = $score_final - $score_unscaled ;
			$line .= sprintf "%6.2f %7.2f ", $score_final, $handicap ;
			$total_handicap += $handicap       if $handicapped ;
			$total_unscaled += $score_unscaled if $handicapped ;
				# Section rank: 1 sp + 3 char rank field + 2 spaces, then single space
				# delimiter
			$line .= ' ' . center ($usra,3) . '   ' ;
			$line .= sprintf "%6.2f", $score_unscaled ;
		} else { # not handicapped ...
			$sra = ' ' if $sra eq '.' and $nstrats == 1 ; # omit '.' if only 1 strat
			if ( $nstrats == 1 ) { 
					# Section rank: 3 char rank field + 2 spaces, then single space delimiter
				if ( $Overall_flag ) {
					$line .= center ($sra,3) . '   ' ;
				} else {
					# Section rank: 3 char rank field + 2 spaces, then single space delimiter
					$line .= center ($sra,3) . '   ' ;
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

	  ###########################################################################
	  #           final session of a multi-session Tournament event             #
	  #           Add Session score                                             #
	  if ($nsessions > 1 and $session_num == $nsessions) {
				# substitute session score in the section score column
			$score_final = $score_session ;
			$line .= (sprintf " %7.2f", $score_final) ;
		}
	  ###########################################################################
		# Section Score
		else {
				# if Overalls, score is offset 1 char to the right!
		  $line .= ' ' if $Overall_flag and $nstrats > 1 ;
		  if ( $nstrats == 1 ) {
			  $line .= (sprintf "%6.2f", $score_final) if not $handicapped ;
		  } else {
			  $line .= (sprintf " %7.2f", $score_final) if not $handicapped ;
		  }
		}

		# Pct
		$line .= sprintf " %6.2f", $pct if $pct > 0;

		# Score Adjustment
		if ( $adjusted ) {
			$total_adjustment += $pairhash{$pair_id}{'score_adjustment'} ;
			if ( $pairhash{$pair_id}{'score_adjustment'} != 0 ) {
				$line .= sprintf "   %5.2f", $pairhash{$pair_id}{'score_adjustment'} ;
			} else {
				$line .= ' ' x 8 ;
			}
		}

		# Award amount - new v4.1; modify award by nbds-played/18 Award
		# amount - new v4.2; modify award by nbds-played/18 for
		# club-masterpoint games


		# added code to find nbds played
		my %currschash = %{ $gm->{'event'}[$event]{'section'}{$section} };
		$rounds          = $currschash{'rounds'};
		$boards_per_round= $currschash{'boards_per_round'};
		$nbds = $rounds * $boards_per_round ; 
		
		if ($handicapped) {
			if ( $mp[0] > 0 ) {
				if ( exists $mp[1] ) {
					$line .= sprintf " %5.2f ", $mp[0] + $mp[1] ;
				} else {
					$line .= sprintf " %5.2f ", $mp[0] ;
				}
				# if handicapped, maybe earned only handicapped award 
			} elsif ( exists $mp[1] and $mp[1] > 0 ) {
				$line .= sprintf " %5.2f ", $mp[1] ;
			} else { # no winnings today ...
				$line .= '       ' ; # fieldwidth=7
			}
			$line .= "\n\n" if ! $isindy ;
			print RESULTS "$line" ;
		} else { # not handicapped
			if ( $mp[0] > 0 ) { # black pt award; boost only if Club Mp game
					
				if ($rating =~ m/^Club Ma/i and $nbds > 18) { # for RWG 4.1
					$nbds = $nbds>27 ? 27 : $nbds ; # augment scores only up to 27 bds
						# new inflated award by n/18
					my $newaward = sprintf " %5.2f", $mp[0]*$nbds/18 ;
					# 	DEBUG
					# print "Rating=$rating; rounds=$rounds @ $boards_per_round bdsPerRnd = $nbds bds;"
					# print " modifying section $section award pair $pair award $mp[0] by $nbds\/18 = $newaward\n";
					$line .= $newaward ;
				} else {
					####  Add non-pigmented special game award mod here
					$line .= sprintf " %5.2f", $mp[0] ; # no award adjustment
				}
			} else { # no winnings today ...
				$line .= '       ' ;
			}
			# ? append mp Award color or reason? 'Red' or '(SA)'  who knows?
			# Best guess - if more than one mpcolor, omit reason, append 3-character
			# color; if only one color, add reason in ()
			if ( scalar @mpcolors > 1 ) {  # if > 1 possible color award
				$mppadding = (length $line) - 5 ; # offset second line by this many spaces
				if ( $mp[0] > 0 ) {
					$line .= sprintf "%-4s\n", $Clr{$pg[0]} ; # append the 3-char color
				} else {
					$line .= "   \n" if $nstrats > 1; 
					$line .= "   \n" if $nstrats == 1; 
				}
				# should always be true.  If there was more than 1 color award and you
				# won color 1, you will almost have had to win some color 2 award too.
				if ( $mp[1] > 0 ) { 
					# if first award was Gold, combine the red/black in the next line
					# (Inst MP game)
					if ( $pg[0] eq 'G' ) {
						# padding spaces for second line containing second color award
						$line2 = ' ' x $mppadding ;
						my $RBcombined = 'R/B' ; # special case add a second line 
																		 # with second color award amount
						$line2.= sprintf "%5.2f%-4s\n", $mp[1]+$mp[2], $RBcombined;
					} else { # only 2 colors, usually R & B
							# padding for second line containing second color award
						$line2 = ' ' x $mppadding ;
							# add a second line with second color award amount
						$line2.= sprintf "%5.2f%-4s\n", $mp[1], $Clr{$pg[1]}; 
					}
				} else {
					$line2 ="\n";
				}
				print RESULTS "$line" ;
				print RESULTS "$line2" if (length $line2) > 1 ;
			} else { # regular club black points so just append the reason, then add  
							 # a blank line
				if ( $mp[0] > 0 ) {
					if ( $nstrats > 1 ) {
							# strip off 'S' from 'SA' reason if no overalls
						$reason =~ s/S// if not $Overall_flag ;
						$line .= sprintf "(%s)", $reason ;
						$line .= ' ' if not $Overall_flag;
					} else { # if nstrats==1 and Overall_flag true, add (O) for reason
						$reason =~ s/A// ; # strip off 'A' from 'O/SA' reason if only 1 strat 
						$line .= sprintf "(%s)", $reason if $Overall_flag ;
						$line .= ' '; # reason not req'd if only 1 strat
					}
				} else { # no winnings today ...
						$line .= '   ' if $nstrats == 1 and $Overall_flag ;
						$line .= '   ' if $nstrats > 1 ;
				}

	      #########                                                ##################
	      #            Tournament addition for multi-session event:                 #
	      #                 print next session table assignment                     #
	      #########                                                ##################
	      if ($nsessions > 1 and $session_num < $nsessions) {
			    $next_dir = $next_dir eq 'E' ? 'E-W' : $next_dir eq 'N' ? 'N-S' : '' ;
			    if ($next_table > 0) {
			      $line .= sprintf "   %s - %2u - %s", $next_section, $next_table, $next_dir;
          } else { # one session
			      $line .= "   One Session" ;
          }
	      }

				if ($isbam) {
					print RESULTS "$line\n\n"  ;
					print RESULTS "$line3\n\n" ;
				} elsif ($isindy) {
					print RESULTS "$line\n\n" ;
				} else { # ispairs
					print RESULTS "$line\n" ;
				}
			}
		} # not handicapped
	} # foreach $pair
	print RESULTS "\n\n" if not $isindy ;

	# format the score line
	# convert $total_score to fp string
	$total_score    = sprintf "%8.2f", $total_score ;
	$total_carryoverscore = sprintf "%8.2f", $total_carryoverscore ;
	$total_sessionscore   = sprintf "%8.2f", $total_sessionscore ; 
	$total_handicap = sprintf "%8.2f", $total_handicap if $handicapped ;
	$total_unscaled = sprintf "%8.2f", $total_unscaled if $handicapped ;
		# if overalls, score is pushed over 1 column, unless only 1 strat.  thanks.
	$Score_column++ if $Overall_flag and $nstrats > 1 ; 
	my	$totalscorepadding ;
	if ($isindy) {
		$totalscorepadding = " " x ($Score_column - 25 - length $total_score ) ;
	} else {
		$totalscorepadding = " " x ($Score_column - 48 - length $total_score ) ;
	}
	###########################################################################
	#           final session of a multi-session Tournament event             #
	#           Add Overall Score, Carry Over, Section score                  #
	if ($nsessions > 1 and $session_num == $nsessions) {
		$line   = sprintf "                                          Totals                      %s%s                   %s", 
		  $total_score, $total_carryoverscore, $total_sessionscore;
	} else {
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
	}
	print RESULTS "$line\n" ;
}

sub team_header_table {
	my $line ; # string

	# set Qual
	foreach my $team ( keys %{ $gm->{'event'}[$event]{'section'}{$section}{'entry'} } ) {
		foreach my $rnk ( 0 .. 2 ) {
			$Qual++ if (exists $teamhash{$team}{'rank'}[$rnk] and 
							           $teamhash{$team}{'rank'}[$rnk]{'qual_flag'} > 0 ) ;
		}
	}

	my $flt1teams = 0 ;
	my $flt2teams = 0 ;
	my $flt3teams = 0 ;
	$flt1teams = scalar ( keys %{ $gm->{'event'}[$event]{'section'}{$section}{'entry'} } );
	foreach my $team    ( keys %{ $gm->{'event'}[$event]{'section'}{$section}{'entry'} } ) {
		$flt = $teamhash{"$team"}{'strat_num'}; # 1=A,2=B,3=C
		$flt2teams++ if $flt >= 2 ; 
		$flt3teams++ if $flt == 3 ; 
	}
	my $TEAMSINSTRATstring ; 
		# omit 'A=' if only 1 strat 
	$TEAMSINSTRATstring  = $nstrats   > 1 ? "TEAMS IN STRAT $Flt[1]=$flt1teams" : "TEAMS>   $flt1teams" ; 
	$TEAMSINSTRATstring .= $nstrats   > 1 ?               "/$Flt[2]=$flt2teams" : '' ;
	$TEAMSINSTRATstring .= $nstrats   > 2 ?               "/$Flt[3]=$flt3teams" : '' ;

	$line = sprintf "\nEVENT>%-64s|Page> 1\n", $event_name;
	print RESULTS "$line" ;
	print RESULTS "------------------------,---------------------,----------------------- ---------\n";

	if ( $rating =~ m/STAC/ or $rating =~ /Sectional/i ) {
		if ( $event_code ne '' ) {
			# $line = sprintf "DATE>%-19s|SANCTION>%-12s| %10s %5s|EVENT CODE>%04u\n", $date, $sanction, $slash_date, $time, $event_code;
			# change EVENT CODE>%04u to EVENT CODE>%04s - i.e. string as in "UO01", instead of float  RG4.5
			$line = sprintf "DATE>%-19s|SANCTION>%-12s| %10s %5s|EVENT CODE>%04s\n", 
													$date, $sanction, $slash_date, $time, $event_code;
		} else {
			$line = sprintf "DATE>%-19s|SANCTION>%-12s| %10s %5s\n", 
													$date, $sanction, $slash_date, $time;
		}
	} else {
		$line = sprintf "DATE>%-19s|CLUB NO.>%-10u  | %10s %5s\n", 
													$date, $club_num, $slash_date, $time;
	}
	
	print RESULTS "$line" ;
	print RESULTS "---------------------,-- --------------------- -----------,---------------------\n";
	if ($director eq ' ') {$director = $city;} # for tournaments
	$line = sprintf "DIR> %-16s|RATING>%-29s|GAME>%s\n", 
									$director, $rating, $event_scoring;
	print RESULTS "$line" ;
	print RESULTS "----------,---------- ,-------------------------,--------- ---------------------\n";
	if ($club eq ' ') {$club = $tournament;} # for tournaments
	$line = sprintf "ROUNDS>%2u |BDS/RD> %2u |MP LIMITS>%-15s|CLUB>%-25s\n", 
									$rounds, $boards_per_round, $MP_LIMITS, $club;
	print RESULTS "$line" ;
	print RESULTS "---------- ----------- ------------------------- -------------------------------\n";
	if ( $ishomestyle ) {
		print RESULTS "PAIRS>   4\n" ;
	} else {
		print RESULTS "$TEAMSINSTRATstring\n" ;
	}

	my $line1 = '--------------------------,--------,----------------------,--------' ;
	my $line2 = '                          | Master |                      | Master ' ;
	my $line3 = ' No Name                  | Points |Name                  | Points ' ;
	my $line4 = '-------------------------- -------- ---------------------- --------' ;
	# Flt ?
	if ( $nstrats > 1 ) { # specify the flight only if there's > 1
		$line1 .= ',-----' ;
		$line2 .= '|     ' ;
		$line3 .= '|  Flt' ;
		$line4 .= ' -----' ;
	}
	# GNT Qualifiers ?
	if ( $Qual ) {
		if ( $nstrats == 1 ) {
			$line1 .= ',----' ;
			$line2 .= '|    ' ;
			$line3 .= '|Qual' ;
			$line4 .= ' ----' ;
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
	if ( $nstrats > 1 ) { # specify the flight only if there's > 1
		$line1 .= ',-------' ;
		$line2 .= '|       ' ;
		$line3 .= '|  Wins ' ;
		$line4 .= ' -------' ;
	} else {
		$line1 .= ',---------' ;
		$line2 .= '|         ' ;
		$line3 .= '|    Wins ' ;
		$line4 .= ' ---------' ;
	}

	$line1 .= ',-------,' ;
	$line2 .= '|       |' ;
	$line3 .= '| Score |' ;
	$line4 .= ' ------- ' ;
	if ( $nstrats == 1 ) { 
		$line1 .= '---------,' ;
		$line2 .= ' Overall |' ;
		$line3 .= '   Rank  |' ;
		$line4 .= '--------- ' ;
	}
	if ( $nstrats == 2 ) {
		$line1 .=         '------------,' ;
		$line2 .=         'Overall Rank|' ;
		$line3 .= sprintf "   %-2s    %-2s |", $Flt[1], $Flt[2] ;
		$line4 .=         '------------ ' ;
	}
	if ( $nstrats == 3 ) {
		$line1 .=         '------------------,' ;
		$line2 .=         '   Overall Rank   |' ;
		$line3 .= sprintf "   %s     %s     %s  |", $Flt[1], $Flt[2], $Flt[3] ;
		$line4 .=         '------------------ ' ;
	}

	print RESULTS "$line1\n";
	print RESULTS "$line2\n";
	print RESULTS "$line3\n";
 	print RESULTS "$line4\n";
	$header_length = length $line3 ;

}

sub	team_award {
	my ($line, $line2 , $line3) ;
	my $mppadding ;
	my $nplayers ;

	my $score_unscaled = 0 ;
	my $total_score = 0 ;
	my $total_wins  = 0 ;

	# hash %Clr defines a 3-character string for each 1-character pigmentation
	my %Clr = ( 'R','Red', 'B','Blk', 'G','Gld', 'S','Sil' ) ;

	# N.B. "$team" below refers to a 'pair' in a Homestyle Pairs game
	foreach my $team ( sort numerically keys 
		%{ $gm->{'event'}[$event]{'section'}{$section}{'entry'} } ) {

		$eligible    = $teamhash{$team}{'eligibility'}; # not eligible if > 0
		$score_final = $teamhash{$team}{'score_final'};
		$score_unscaled = $teamhash{$team}{'score_unscaled'};

		if (exists $teamhash{$team}{'strat_num'} ) {
			$flt         = $teamhash{$team}{'strat_num'};
		} else {
			$flt         = 1 ; # no strats if all teams in same flight, right Bob?
		}

		if ( $ishomestyle ) {
			if ( $event_scoring_id == 7 ) { # VPs 
				$total_score += $score_final ; 
			} else { # W-L
				$total_score += $score_unscaled ; # wins
			} # elsif ( IMPS ) ??
		}
		else {
			$total_score += $score_final ; # keep a running total of all scores
		}

		$nplayers = scalar @{$teamhash{$team}{'player'}} ;
		# get Award
		my ( @name, @city_state, %mp, %pg, %reason, @awardstr, @matches);

		foreach my $plyr ( 0 .. $nplayers-1 ) { # $plyr = 4 to 6 members: 0,1,2,3[,4,5] 
			$name[$plyr]       = $teamhash{$team}{'player'}[$plyr]{'fname'} .
	   	                   " $teamhash{$team}{'player'}[$plyr]{'lname'}";
			$city_state[$plyr] = $teamhash{$team}{'player'}[$plyr]{'city'} .
			                   " $teamhash{$team}{'player'}[$plyr]{'state'}" ;
				# added 1/2/2023 RWG
			$matches[$plyr]    = $teamhash{$team}{'player'}[$plyr]{'matches_played'}; 

			# assign player mp award, if any, plus its color and reason
			if (exists $teamhash{$team}{'award'} ) {
				foreach my $clr (0 .. $#mpcolors) { # 0, 1, ...
						# MP award amount
					$mp{$plyr}{$clr}   = $teamhash{$team}{'player'}[$plyr]{'award'}{'total'}[$clr]->[0] ; 
						# MP single letter color 
					$pg{$plyr}{$clr}   = $teamhash{$team}{'player'}[$plyr]{'award'}{'total'}[$clr]->[1] ; 
						# 'SA' or 'OB' etc.
					$reason{$plyr}     = $teamhash{$team}{'player'}[$plyr]{'award'}{'total'}[$clr]->[2] ; 
				}
			} else {
				foreach my $clr (0 .. $#mpcolors) { # 0, 1, ...
					$mp{$plyr}{$clr} = 0 ; # alas, no TEAM award at all
					$pg{$plyr}{$clr} = '' ;
					$reason{$plyr}   = '' ;
				}
			}

			# find mp Award color or reason? '1.23Red' or '1.23(B)'.  Must do this
			# on a per-player basis, since each player can possibly earn different
			# award amounts.  Best guess - if more than one mpcolor, omit reason,
			# append 3-character color; if only one color, add reason in ()

				# more than one color award?
			if ( scalar @mpcolors > 1 ) {

				foreach my $clr ( 0, 1 ) {

					if ( $mp{$plyr}{$clr} > 0 ) {
							# append the 3-char color;
						$awardstr[$plyr]->[$clr] = sprintf "%5.2f%3s", 
																			 $mp{$plyr}{$clr}, $Clr{$pg{$plyr}{$clr}} ; 
					} else {
						$awardstr[$plyr]->[$clr] = '        ' ; # 8 spaces
					}
				}

				# no color; just regular club black points so append the reason, 
				# then add a blank line
			} else { 
				 	# rg4.5 for 'player' with no $plyr number entry:  
					# e.g. $mp[$plyr] "Sophie", the dog
				if ( $mp{$plyr}{0} ) {

					if ( $nstrats > 1 ) { # add '(strat)' only if more than 1

						if ( defined $reason{$plyr} and $reason{$plyr} =~ /O/ ) {
								# remove 'O from OA/OB/OC' - all awards inside () are overall
							$reason{$plyr} =~ s/O// ;     
							$awardstr[$plyr]->[0] = sprintf "%5.2f(%s)", $mp{$plyr}{0}, $reason{$plyr} ;
						} else {
							$awardstr[$plyr]->[0] = sprintf "%5.2f   ", $mp{$plyr}{0} ;
						}

					} else {
						$awardstr[$plyr]->[0] = sprintf "%5.2f   ", $mp{$plyr}{0} ;
					}

				} else {
					$awardstr[$plyr]->[0] = '        ' ; # 8 spaces
				}

				$awardstr[$plyr]->[1] = '        ' ; # 8 spaces
			}
		}

		# get rank
		if ( exists $teamhash{$team}{'rank'}[0]{'overall_rank_low'} ) {
			# Strat A overall rank and possible qual
			# Rank can include ties - 1/2  or 3/5.  
			# First # is _rank_low, second # is _rank_high
			my $oral = $teamhash{$team}{'rank'}[0]{'overall_rank_low'} ;
			my $orah = $teamhash{$team}{'rank'}[0]{'overall_rank_high'} ;
			$ora = $oral > 0 ? $oral : '.' ;
			$ora.= $orah > 0 ? "/$orah" : '' ;
#			$ora = ' NE' if $eligible == 10 and $flt == 1 ;
			$ora = ' NE' if $eligible == 10 ;
			$qa = ( $teamhash{$team}{'rank'}[0]{'qual_flag'} > 0 ) ? 
							( $teamhash{$team}{'rank'}[0]{'qual_flag'} == 15000 ) ? ' NE' : 'Q' 
							: ' ' ;

			# Strat B overall rank and possible qual
			# if this player is in flight B or C, they are eligible for 
			# strat A ranking too
			if ( $flt > 1 ) { # flight B or C
				if ( exists $teamhash{$team}{'rank'}[1] ) {
					my $orbl = $teamhash{$team}{'rank'}[1]{'overall_rank_low'} ;
					my $orbh = $teamhash{$team}{'rank'}[1]{'overall_rank_high'} ;
					$orb = $orbl > 0 ? $orbl : '.' ;
					$orb.= $orbh > 0 ? "/$orbh" : '' ;
					$qb = ( $teamhash{$team}{'rank'}[1]{'qual_flag'} > 0 ) ? 
									( $teamhash{$team}{'rank'}[1]{'qual_flag'} == 15000 ) ? ' NE' : 'Q' 
									: ' ' ;
				} else { 
					$orb = '.' ; $qb = ' ' ; 
				}
		 		# flight A players ineligible for B award and quals
			} else { $orb = '.' ; $qb = ' ' ; }
			$orb = ' NE' if $eligible == 10 and $flt >= 2 ;
	
			# Strat C overall rank and possible qual
			# if this player is in flight C, they are eligible for 
			# strat A & B ranking too
			if ( $flt > 2 ) { # flight C only
				 	# for teams, sometimes flt C teams have no rank[2] array!!
				if ( exists $teamhash{$team}{'rank'}[2] ) {
					my $orcl = $teamhash{$team}{'rank'}[2]{'overall_rank_low'} ;
					my $orch = $teamhash{$team}{'rank'}[2]{'overall_rank_high'} ;
					$orc = $orcl > 0 ? $orcl : '.' ;
					$orc.= $orch > 0 ? "/$orch" : '' ;
					$qc = ( $teamhash{$team}{'rank'}[2]{'qual_flag'} > 0 ) ? 
									( $teamhash{$team}{'rank'}[2]{'qual_flag'} == 15000 ) ? ' NE' : 'Q' 
									: ' ' ;
				} else { 
					$orc = '.' ; $qc = ' ' ; 
				}
				# flight A & B players ineligible for C award and quals
			} else { $orc = '.' ; $qc = ' ' ; }
			$orc = ' NE' if $eligible == 10 and $flt == 3 ;
		}

		# get wins
		# Sum each team's wins from each round in the match table, but only if
		# match table is found.  If no match table, final wins are in
		# 'score_unscaled' in team hash, or 'score_unscaled' in player hash if
		# homestyle (without match table)
		my $wins = 0 ;
		for my $rnd ( 0 .. $rounds-1) { # array of rounds
			if ( $isteams ) {
				 	# if W/L, VPs field contains fractions of wins
				if ( $event_scoring =~ m/win/i and exists $matchhash{$team}[$rnd]{'VPs'} ) {
					$wins += $matchhash{$team}[$rnd]{'VPs'} ;
				} elsif (exists  $matchhash{$team}[$rnd]{'wins'} ) {
					$wins += $matchhash{$team}[$rnd]{'wins'} ;
				} else {
					$wins = $teamhash{$team}{'score_unscaled'} ; # one-round final scoring
					next ; # no need to continue looping through round-by-round
				}
			} else { # ishomestyle 
				if ( $have_matches ) { # sum wins from match table if exists
					$wins += $matchhash{$team}[$rnd]{'wins'} ;
				} else {
					$wins  = $teamhash{$team}{'score_unscaled'} ;
					next ; # no need to continue looping through round-by-round
				}
			}
		}
		$total_wins  += $wins ; # running total of wins for all teams
		my ($line1, $line2, $line3, $line4, $line5, $line6 ) ;
		if ( $ishomestyle ) {

			$line1   = sprintf " %2u %-22s %8s %-22s %8s ",
						$team,   $name[0], $awardstr[0]->[0], $name[1], $awardstr[1]->[0];
			$line2   = sprintf "    %-22s %8s %-22s %8s ", 
						$city_state[0], $awardstr[0]->[1], $city_state[1], $awardstr[1]->[1];

		} else {

			$line1   = sprintf "    %-22s %8s|%-22s %8s|",
					  $name[0], $awardstr[0]->[0], $name[1], $awardstr[1]->[0];
			$line2   = sprintf "    %-22s %8s|%-22s %8s|",
		 				$city_state[0], $awardstr[0]->[1], $city_state[1], $awardstr[1]->[1];
			$line3   = sprintf " %2u %-22s %8s|%-22s %8s|",
						$team, $name[2], $awardstr[2]->[0], $name[3], $awardstr[3]->[0];
			$line4   = sprintf "    %-22s %8s|%-22s %8s|", 
						$city_state[2], $awardstr[2]->[1], $city_state[3], $awardstr[3]->[1];
		}	

		# if more than 4 players on a team, show how many matches each player
		# played in parens after the city_state.

		if ( $nplayers > 4) { # 5th player on team?
			$city_state[0] .= " ($matches[0]\/$rounds)";
			$city_state[1] .= " ($matches[1]\/$rounds)";
			$city_state[2] .= " ($matches[2]\/$rounds)";
			$city_state[3] .= " ($matches[3]\/$rounds)";
			$city_state[4] .= " ($matches[4]\/$rounds)";

			$line1   = sprintf "    %-22s %8s|%-22s %8s|",
						$name[0], $awardstr[0]->[0], $name[1], $awardstr[1]->[0];
			$line2   = sprintf "    %-22s %8s|%-22s %8s|", 
						$city_state[0], $awardstr[0]->[1], $city_state[1], $awardstr[1]->[1];
			$line3   = sprintf " %2u %-22s %8s|%-22s %8s|",
						$team,   $name[2], $awardstr[2]->[0], $name[3], $awardstr[3]->[0];
			$line4   = sprintf "    %-22s %8s|%-22s %8s|", 
						$city_state[2], $awardstr[2]->[1], $city_state[3], $awardstr[3]->[1];
			$line5   = sprintf "    %-22s %8s|", 
						$name[4],          $awardstr[4]->[0];
			$line6   = sprintf "    %-22s %8s|", 
						$city_state[4],    $awardstr[4]->[1];
		}

		if ( $nplayers > 5) { # 6th player on team?
			$city_state[5] .= " ($matches[5]\/$rounds)";
			$line5   .= sprintf "%-22s %8s|", $name[5],       $awardstr[5]->[0] ;
			$line6   .= sprintf "%-22s %8s|", $city_state[5], $awardstr[5]->[1];

		} else {

			$line5   .= ' ' x 31 . '|' ; # blank field space if no 6th player
			$line6   .= ' ' x 31 . '|' ;
		}

		# Flight?
		if ( $ishomestyle ) { # Flt + wins + score go on line1
			if ($nstrats > 1 ) {
				$line1 .= sprintf " %2s  ", $Flt[$flt] ;
				$line2 .= ' ' x 5 ;
			}
		} else {
			if ($nstrats > 1 ) {
				$line1 .= ' ' x 5 ;
				$line2 .= ' ' x 5 ;
				$line3 .= sprintf " %2s  ", $Flt[$flt] ;
				$line4 .= ' ' x 5 ;
				$line5 .= ' ' x 5 ;
				$line6 .= ' ' x 5 ;
			} # no flight field if only 1 strat
		}

		# Qual ?
		if ( $Qual ) {
			if ($nstrats == 1 ) {
				$line1 .= ' ' x 4  ;
				$line2 .= ' ' x 4  ;
				$line3 .= ' ' . center ($qa,3) . ' ' ; # 3 char Qual field + 1 space
				$line4 .= ' ' x 4  ;
				$line5 .= ' ' x 4  ;
				$line6 .= ' ' x 4  ;
			}
			if ($nstrats == 2 ) {
				$line1 .= ' ' x 9  ;
				$line2 .= ' ' x 9  ;
				$line3 .= ' ' . center ($qa,3) . ' ' 
				              . center ($qb,3) . ' ' ;
				$line4 .= ' ' x 9  ;
				$line5 .= ' ' x 9  ;
				$line6 .= ' ' x 9  ;
			}
			if ($nstrats == 3 ) {
				$line1 .= ' ' x 13  ;
				$line2 .= ' ' x 13  ;
				$line3 .= ' ' . center ($qa,3) . ' ' 
				              . center ($qb,3) . ' ' 
											. center ($qc,3) . ' ' ;
				$line4 .= ' ' x 13  ;
				$line5 .= ' ' x 13  ;
				$line6 .= ' ' x 13  ;
			}
		}

		# Wins
		if ( $ishomestyle ) { # Flt wins and score go on line1

			if ( $wins-(int $wins)==0.5 ) {
				$line1 .= sprintf "    %5.2f", $wins ;
				$line2 .= ' ' x 9 ;
			} else {
				$line1 .= sprintf "     %u   ", sprintf "%1.0f", $wins ;
				$line2 .= ' ' x 9 ;
			}

		} else {

			if ($nstrats > 1 ) {

				$line1 .= ' ' x 8 ;
				$line2 .= ' ' x 8 ;
				# if $wins contains a tie (0.5), print %5.2f; 
				# otherwise, round and print as unsigned int
				if ( $wins-(int $wins)==0.5 ) {
					$line3 .= sprintf "   %5.2f", $wins ;
				} else {
					$line3 .= sprintf "    %u   ", sprintf "%1.0f", $wins ;
				}
				$line4 .= ' ' x 8 ;
				$line5 .= ' ' x 8 ;
				$line6 .= ' ' x 8 ;

			} else { # 1 strat

				$line1 .= ' ' x 9 ;
				$line2 .= ' ' x 9 ;
				if ( $wins-(int $wins)==0.5 ) {
					$line3 .= sprintf "    %5.2f", $wins ;
				} else {
					$line3 .= sprintf "     %u   ", sprintf "%1.0f", $wins ;
				}
				$line4 .= ' ' x 9 ;
				$line5 .= ' ' x 9 ;
				$line6 .= ' ' x 9 ;
			}
		}

		# Score
		if ( $ishomestyle ) { # Flt+wins+score+ranking (as ".") go on line1

			if ( $event_scoring_id == 7 ) { # VPs 
				$line1 .= sprintf "  %6.2f", $score_final ;
			} else { # W-L
				$line1 .= sprintf "  %6.2f", $score_unscaled ;
			}
			$line2 .= " \n" ;

		} else {

			$line1 .= "|\n" ;
			$line2 .= "|\n" ;
			$line3 .= sprintf "| %6.2f ", $score_final ;
			$line4 .= "|\n" ;
			$line5 .= "|\n" ;
			$line6 .= "|\n" ;
		}

		# Overall ranking ?
		if ( $ishomestyle ) { # no overalls for homestyle pairs;
		 											#	"." instead for each Flt
			if ( $nstrats == 1 ) { 
					# no ranking if only 1 strat - huh? 
					# Don't you still have 4 pairs to rank?
				$line1 .= "\n" ; 
			}
			if ( $nstrats == 2 ) {
				$line1 .= sprintf "   %-2s    %-2s\n", '.', '.' ;
			}
			if ( $nstrats == 3 ) {
				$line1 .= sprintf "   %s     %s     %s\n", '.', '.', '.' ;
			}
		}

		else { # not homestyle pairs

				# omit '.' if only 1 strat
			$ora = ' ' if $ora eq '.' and $nstrats == 1 ; 
			$line3  .= '  ' . center($ora, 3) . ' ' ;

			if ( $nstrats > 1 ) { 
			$line3  .= '  ' . center($orb, 3) . ' ' ;
			}
			if ( $nstrats > 2 ) { 
			$line3  .= '  ' . center($orc, 3) . ' ' ;
			}
			$line3 .= ' ' if $nstrats > 1 ; # ugh
			$line3 .= "\n" ;
		}

		print RESULTS $line1, $line2 ;
		print RESULTS $line3, $line4 if not $ishomestyle ;
		print RESULTS $line5, $line6 if $nplayers > 4 ;
  	print RESULTS $ishomestyle ? "\n" : '- ' x ($header_length/2) . "\n" ;
	} # foreach $team

		# format the score line
		# convert $total_score to fp string
	my $TOTALS  = ' ' x ($header_length - 42) ; 
	$TOTALS  = ' ' x ($header_length - 33) if $nstrats==1; 
	$TOTALS  = ' ' x ($header_length - 36) if $nstrats==2; 
	$TOTALS .= sprintf "TOTALS %7.2f %7.2f\n\n", $total_wins, $total_score ;
	print RESULTS $TOTALS ;
}

sub	team_recap {
	my ($line1, $line2) ;
	my $round_header  ;

	# xlate num to chars
	my %wlresult = ( 0=>'L', 1=>'W', 0.5=>'TIE', 0.25=>'LT', 0.75=>'WT' ) ; 

	my $centered_event_name = center ($event_name, 92) ;
	print RESULTS "$centered_event_name\n\n" ;
	print RESULTS "                                         **ROUND**                                          \n" ;
	$round_header = 'TEAM #' ;
	for my $rnd ( 1 .. $rounds ) { # array of rounds
		$round_header .= "         $rnd" ;
	}
	print RESULTS "$round_header\n  \\\/\n" ;

	# use the entry list of teams.  Something weird about 'matches' hash list:
	# it has 'matches' in the list!
	foreach my $team (sort numerically keys 
		%{ $gm->{'event'}[$event]{'section'}{$section}{'entry'} } ) {
		$line1 = sprintf "%4u>     ", $team ;
		$line2 = '      ' ;

	 	foreach my $rnd ( 0 .. $rounds-1 ) { # 0,1 ... number of rounds-1
			# 10 character field, centered
			my $matchandresults = center ((sprintf "v%u %-d",  
																		$matchhash{$team}[$rnd]{'vs_team'}, 
																		$matchhash{$team}[$rnd]{'IMPs'}), 
																		10);
			$line1 .= sprintf "%10s", $matchandresults ;
			my $score = $matchhash{$team}[$rnd]{'VPs'} ; 

			if ( $event_scoring =~ m/win/i ) {
				$line2 .= sprintf "       %3s"  , $wlresult{$score}; 
			} else {
				$line2 .= sprintf "        %2u"  , $score; 
			}
		}	

		print RESULTS "$line1\n$line2\n\n" ;
	}
}
