#!/usr/local/bin/perl -w
# open the score file and find Player.  If not found, move on.

use FindBin; 
use lib $FindBin::Bin; 

use Config;
use JSON::PP;
use ACBLgamedecode; 

# begin code -----------------------------------------------------------------------

my $Player  = defined $ARGV[0] ? $ARGV[0] : "Garvin" ;
my $debug   = defined $ARGV[1] ? 1        : 0;

# Exit codes
my $EXIT_SUCCESS          =   0;
# my $EXIT_ARG_PARSING    =  -1;
my $EXIT_FILE_ERR         =  -2;
my $EXIT_BWS_ERR          =  -3;

# ------------ accumulate results in the output txt file named below
$Outfile = "PlayerResults/${Player}_boards.txt" ;
open  OUTFILE, ">$Outfile" or die "$_: $!";

# print the column headers
print OUTFILE " \t\t\tMatrix of Poss Contracts\n";
print OUTFILE "Score\tPlayer\t\t   N     S     E     W\tNS\tNS\tNS\tEW\tEW\tEW\tcontr\tdeclr\trslt\tOL\t...\n";
print OUTFILE "file\tEntry\tBd\tCDHSN\tCDHSN\tCDHSN\tCDHSN\tpr\traw\tmp\tpr\traw\tmp\t\t\t\t...\n";

# my $stdout = "PlayerResults/$Player.stdout" ;
# open (STDOUT, ">$stdout") or die "$_: $!";
my $stderr = "PlayerResults/$Player.stderr" ;
open (STDERR, ">$stderr") or die "$_: $!";

print "debug mode on\n" if $debug;
my ($basename, $mae, $root, $bwsf, $txtf);

$thisyear = (localtime)[5] + 1900 ; # year since 1900, when time evidently began
for $year (2014..$thisyear) {

	@year_chars = split //, "$year" ; #split the year string
	$subyear = $year_chars[2] . $year_chars[3] ; #these two digits begin the file names

	print "Analyzing $year results for $Player\n";

	@ACfiles    =
	</Users/Rick/SkyDrive/Documents/Bridge_Club_business/albanycorvallisbridgeclub.org/game_scores/results/$year/12/$subyear*.AC[MAE]> ;

	foreach my $acf (@ACfiles) {
		if ( $acf =~ m/($subyear\d{4}\.AC[MAE])/i ) {
			$basename = $1 ;
			$basename    =~ s/\.AC[MAE]// ;
			$mae  = substr ( $acf,-1,1) ;
			$root = substr ( $acf,0, length ($acf)-4 );
			$bwsf = $root . $mae . ".BWS" ;
			$txtf = $root . $mae . ".txt" ;
	
			$acfile = $basename . ".AC" . $mae;
			print "Parsing $acfile\n";
#			print "acf: $acf\nbwsf: $bwsf\ntxtf: $txtf\n";
			if ( not -s $bwsf ) {
				print "BWS file $basename${mae}.BWS not found\n";
				next ;
			}
			if ( not -s $txtf ) {
				print "txt file $basename${mae}.txt not found\n";
				next ;
			}
		}

		open  HR, "$txtf" or die "$_: $!";
		my (%poss_contracts, $bd ) ;
		while (<HR>) {
			if ( m/^Session:\s+(\w+)/ ) {
				my $session = $1 ;
				print "session $session \n";
			}
			if ( m/^BD:\s+(\d+)/ ) {
				$bd = $1 ;
				print "parsing bd $bd \n";
			}
			if ( m/\s+N\s+([-\d+])s+([-\d+])s+([-\d+])s+([-\d+])s+([-\d+])/ ) {
				$poss_contracts{$bd}{'N'} = ($1, $2, $3, $4, $5) ;
				print "$1 $2 $3 $4 $5\n" if $bd==1;
			}
			if ( m/\s*S\s+([-\d+])s+([-\d+])s+([-\d+])s+([-\d+])s+([-\d+])/ ) {
				$poss_contracts{$bd}{'S'} = ($1, $2, $3, $4, $5) ;
			}
			if ( m/\s*E\s+([-\d+])s+([-\d+])s+([-\d+])s+([-\d+])s+([-\d+])/ ) {
				$poss_contracts{$bd}{'E'} = ($1, $2, $3, $4, $5) ;
			}
			if ( m/\s*W\s+([-\d+])s+([-\d+])s+([-\d+])s+([-\d+])s+([-\d+])/ ) {
				$poss_contracts{$bd}{'W'} = ($1, $2, $3, $4, $5) ;
			}
		}
		print "poss_contracts{$bd}{'W'} ",join (' ',$poss_contracts{$bd}{'W'}), "\n";

		my ($err, $gm) ;
# Include contracts, results, and opening leads from an electronic scoring file. 
		($err, my $bws) = ACBLgamedecode::readBWSfiles($bwsf); 
	  if ($err) {
    	print STDERR "Failed to parse BWS file(s).\n$err\n";
    	next ;
  	}
		($err, $gm) 		= ACBLgamedecode::decode($acf, undef, $bws); 
		if ($err == -257) {
    	print STDERR "Not an ACBLscore game file: $acf (skipped)\n";
			next ;
  	}

		my $car = $gm->{'event'}[0]{'combining_and_ranking'} ;
		print "number of elements in car ", scalar @{$car}, "\n" ;
		print "number of elements in car->[0] ", scalar @{$car->[0]}, "\n" ;
		print "number of elements in car->[0][0] ", scalar @{$car->[0][0]}, "\n" ;
		print "number of elements in car->[1][0] ", scalar @{$car->[1][0]}, "\n" if defined $car->[1];
		print "car->[0][0][0] = $car->[0][0][0] \n" ;
		print "car->[0][0][1] = $car->[0][0][1] \n" if defined $car->[0][0][1];
		print "car->[1][0][0] = $car->[1][0][0] \n" if defined $car->[1];

		my (@section_list, $s, $sctn, $highest_pairnum, @entry_list, $name1, $name2, $is_howell,
	 			$entry, $pair_num, $player_entry, $player_dir);
		my $found_player = 0 ;
		@section_list = sort alpha keys ($gm->{'event'}[0]{'section'});
		print " --sections:",join (',',@section_list), "\n";

		foreach $s (@section_list) {		
			$sctn = $gm->{'event'}[0]{'section'}{$s};
			# print "section letter $sctn->{'letter'}\n" ;
			$is_howell = $sctn->{'is_howell'};
			$highest_pairnum = $sctn->{'highest_pairnum'} if exists $sctn->{'highest_pairnum'};
			@entry_list = sort alpha keys ($sctn->{'entry'}) ;
			foreach my $entry (@entry_list) {
				# print "entry $s$entry pair:\n";
				$name1= $sctn->{'entry'}{$entry}{'player'}[0]{'fname'} .
	     			  " $sctn->{'entry'}{$entry}{'player'}[0]{'lname'}";
				$name2= $sctn->{'entry'}{$entry}{'player'}[1]{'fname'} .
	        		" $sctn->{'entry'}{$entry}{'player'}[1]{'lname'}";
				# print "\tname1: $name1\n\tname2: $name2\n";
				if ( ($name1 =~ /$Player/i ) ) {
					$found_player = 1 ;
					if (not $is_howell) {
						$player_dir = "N" if $entry =~ /N/ ;
						$player_dir = "E" if $entry =~ /E/ ;
						$entry =~ s/[NE]//; # strip off the direction
					}
					$player_entry = $s . $entry . $player_dir ;
					print "Found Player $Player: $player_entry\n" ;
				}
				if ( ($name2 =~ /$Player/i ) ) {
					$found_player = 1 ;
					if (not $is_howell) {
						$player_dir = "S" if $entry =~ /N/ ;
						$player_dir = "W" if $entry =~ /E/ ;
						$entry =~ s/[NE]//; # strip off the direction
					}
					$player_entry = $s . $entry . $player_dir ;
					print "Found Player $Player: $player_entry\n" ;
				}
			} # entry
		} # section
		next if not $found_player ;
		$pair_num = $entry; # found Player; player_dir=dir unless Howell
		@board_list = sort alpha keys ($sctn->{'board'}) ;
	} # acf
} # year

sub alpha {$a cmp $b } ;
sub numerically { $a <=> $b };
