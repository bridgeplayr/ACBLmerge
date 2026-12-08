  my @bnums = sort {$a <=> $b} keys %bdata;
  
  my ($bstr, $bnum);
  my ($section, $pair_num_ns, $id, $contract, $contractresult, $lead);
  
  for my $ix (0..$#bnums) {
    $bnum = $bnums[$ix];
		my $Nplayer, $Splayer, $Eplayer, $Wplayer;
		my $Nplayer, $Splayer, $Eplayer, $Wplayer;

    my @results = @{$bdata{$bnum}}; # diff structure for pairs vs indy!

    for my $i (0..$#results) {
      my $ns_score = $results[$i]{'ns_score'};
      my $ew_score = $results[$i]{'ew_score'};
			if ($gametype eq 'indy') {
				$ns_score= $results[$i]{'mp_ns'}; $results[$i]{'n_player'}), dqjsesc($results[$i]{'s_player'}),
                  $ew_score, $results[$i]{'mp_ew'}, dqjsesc($results[$i]{'e_player'}), dqjsesc($results[$i]{'w_player'}),
				 	); # new fields RWG
			} else {
      	@vals = ($ns_score, $results[$i]{'mp_ns'}, 
									$results[$i]{'pair_id_ns'},
                  $ew_score, $results[$i]{'mp_ew'}, 
									$results[$i]{'pair_id_ew'} );
			} 
      if ($bwsHasConts || $bwsHasLeads) {
				if ($gametype eq 'indy') {
        	($section, $pair_num_ns) = $results[$i]{'n_player'} =~ /([A-Z]*)(\d+)/;
				} else {
        	($section, $pair_num_ns) = $results[$i]{'pair_id_ns'} =~ /([A-Z]*)(\d+)/;
				}
        # If pair numbers are not prefixed by a section, then it is a one section event.
        $section = $singleSection if !$section;
        if (exists $bsc->{$section}) { $id = $bsc->{$section}->{'ID'}; } else { $id = 0; }

        if ($bwsHasConts) {
          $contract = $bws->{$id}{$bnum}{$pair_num_ns}{'Contract'};
          if (!$contract) {
            push @vals, '""';
            # Typically have an empty string for $CONTRACT when the board is not played
            # because there was no time. Can also happen if pairs are assigned AVE, AVE+,
            # or AVE-. Checking for PASS works around bug in Bridgemate communication
            # with ACBLscore.
            if (!defined $contract || ($ns_score ne '"PASS"' && $ns_score !~ /AVE/) ) {
              $totalMissingContracts++;
              if (!$issuedWarning && !$opt{'quiet'}) {
                print STDERR "Warning: Missing contract for board $bnum with " . 
                  "pair $pair_num_ns seated N-S in section $section.\n";
                $issuedWarning = 1;
              }
            }
          }
          elsif ($contract eq 'PASS') {
            push @vals, dqjsesc('PASS');
          }
          else {
            substr($contract,1,1) = '';
            substr($contract,1,2) = 'N' if substr($contract,1,2) eq 'NT';
            $contract =~ s/ xx/**/;
            $contract =~ s/ x/*/;
            $contractresult = $bws->{$id}{$bnum}{$pair_num_ns}{'Result'};
            $contractresult = '' if $contractresult eq '=';
            $contract .= ' ' . $bws->{$id}{$bnum}{$pair_num_ns}{'NS/EW'};
            $contract .= ' ' . $contractresult if $contractresult;
            push @vals, dqjsesc($contract);
          }
        }
          
        if ($bwsHasLeads) {
          $lead = $bws->{$id}{$bnum}{$pair_num_ns}{'LeadCard'};
        }
      }
    }
    if ($ix > 0) { $bstr .= ",\n"; }
  }
