my $EXIT_7ZIP_ERROR           = -21;
	open (MP, '>c:\acblscor\mp.csv') or die "$! \n"; # build this from $clubfname
  my $clubfname = 'c:\ACBLSCOR\D00MP.LZH'; # ask for this on the command line
  my $data = readLHZfile($clubfname);
  my %mp;
  my ($pnum, $val);
  for ( my $ix=0; $ix < length($data); $ix += 23 ) {
    $pnum = substr($data, $ix, 7);
    # Canonicalize Life Masters.
    $val = ord(substr($pnum,0,1));
    if ($val > 57) { $val -= 25; substr($pnum,0,1) = chr($val); }
    $mp{$pnum} = substr($data, $ix+13, 8) + 0.0;
		# print "# $pnum = $mp{$pnum} \n";
		print MP "$pnum\t\t$mp{$pnum}\n";
  }
	exit;
  
sub readLHZfile {
  # read LHZ archive that contains a single file.
  if (scalar(@_) != 1) { die "function requires 1 argument."; }
  my ($fname) = @_;
  
	# Need to use 7z because the standalone 7za program does not support LZH format.
  my $PROG_BNAME = '7z.exe';
  my $prog_path  = "C:\\ACBLmerge\\" . $PROG_BNAME;
    
  if (! -e $prog_path) {
    print STDERR "Missing application file: $prog_path\n"; exit($EXIT_7ZIP_ERROR);
  }
  if (! -x $prog_path) {
    print STDERR "Application file is not executable: $prog_path\n"; exit($EXIT_7ZIP_ERROR);
  }
  
	# 7z doesn't seem to have a switch for a "quiet" mode, so redirect STDERR to nul.
	open(my $fh, "\"$prog_path\" e -so \"$fname\" 2> nul |");
	if ($! =~ /not recognized as an internal or external command/ ||
	      $! =~ /Missing application file/ ) {
	  print STDERR "Problem using $PROG_BNAME.\n"; exit($EXIT_7ZIP_ERROR);
	}
	binmode($fh);
	local $/ = undef;
	my $data = <$fh>;
	close($fh);
	return $data;
}

