ACBLmerge perl data structures used to create javascript data arrays

pairs:
$pbdata -> %bdata{$hnum} =
                    {'ns_score'     => $ns_score,   'ew_score' => $ew_score, 
         	           'mp_ns'      => $mp_ns,      'mp_ew'    => $mp_ew,
         	           'pair_id_ns' => $pair_id_ns, 'pair_id_ew' => $pair_id_ew};

indy:
$pbdata -> %bdata{$hnum} =
                    {'ns_score'     => $ns_score,   'ew_score' => $ew_score, 
         	           'mp_ns'      => $mp_ns,      'mp_ew'    => $mp_ew,
					   'n_player'   => $n_player,   's_player' => $s_player, 
         	           'e_player'   => $e_player,   'w_player' => $w_player};

deal (hd) data:
$hd->{$bnum}{'deal'} = 'W:' . join(' ',
       $hd{$bnum}{'west'}  = "xxx.xxx.xxx.xxxx" , # these come from readPBN()
       $hd{$bnum}{'north'} = "xxxx.xxx.xxx.xxx" , 
       $hd{$bnum}{'east'}, = "xx.xxxx.xxx.xxxx" ,
       $hd{$bnum}{'south'} = "x.xxxxx.xxxx.xxx" );


Player name & player number
pairs:
$ppy -> %py{$pair_id} = {'player1' => $player1, 'player2' => $player2,
                         'pnum1'   => $pnum1,   'pnum2'   => $pnum2};

Player name & player number
indy:
$ppy -> %py{$pair_id} = {'player1' => $player1, 'pnum' => $pnum1 };

pairs:
$ppn -> %pnn{$player1} = $pnum1;

Player names array (BAM only)
$pynames -> push @pynames, $player1, $player2; 

  # Note: JavaScript does not have associative arrays (there is a kludge based
  # on the object syntax but it is dangerous and we will avoid it here). So just
  # pack the keys and value(s) adjacent and deal with the inefficient "key lookups"
  # in JavaScript. The arrays are not that large so it should not create a big
  # performance issue.

function pairdata() {
  p = ["A1E","Nick Warden","Jane Lackey","A1N","Elaine Cull","Diane Bending","A2E","Ann Larson","Erik Larson","A2N","Janice Boger","T Paul Adams","A3E","Becky McKenzie","Mary Alice Seville","A3N","Sandra Allen","Chloe Jarvinen","A4E","Diann Marten","Tom Marten","A4N","Sheryl Bernard","Catherine Van Fleet","A5E","Meredith Baughman","Karla Stewart","A5N","Eva Bodyfelt","Barbara Livernois","A6E","Eileen Boal","Richard Turnbull","A6N","Mary Powelson","Mavis Tuten"];
  return p;
}

pairs:
function boarddata() {
  var hasContracts=1;
  var hasLeads=1;
  var isindy=0;
  var top=5;
  var handix=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24];
  var times_played=[6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6,6];
  var b=[
[ 50,3.00, "1", -50, 2.00, "1", "3N E -1", 0,"1", "S9", ...
[140,3.00, "1",-140, 2.00, "1  ...
...
return [top, handix, times_played, hasContracts, hasLeads, b, isindy];
}

js function scoreLookup returns:
if Howell: if  nspair: rs= [ns_score, mp_ns,
	        else ewpair: rs= [ew_score, mp_ew

from php code: allocating mtchpts to me-declarer/pard-declarer/defense/PO
[requires $sitting]

        # $Declarer is specified
        if (    $Declarer[$i] != '' ) {
          # player sits N or S
          if (       $sitting[$i] == 'N' ) {
            if (    $Declarer[$i] == 'N') {
              NorSPlayerDeclaring ($i, $currentTop); continue ; } 
            elseif ($Declarer[$i] == 'S') {
              NorSPardDeclaring ($i, $currentTop); continue ; }
            elseif ($Declarer[$i] == 'E' or $Declarer[$i] == 'W') {
              NSdefending ($i, $currentTop); continue ; }
          }
          if (        $sitting[$i] == 'S' ) {
            if (     $Declarer[$i] == 'S') {
              NorSPlayerDeclaring ($i, $currentTop); continue ; } 
            elseif ( $Declarer[$i] == 'N') {
              NorSPardDeclaring ($i, $currentTop); continue ; }
            elseif ( $Declarer[$i] == 'E' or $Declarer[$i] == 'W') {
              NSdefending ($i, $currentTop); continue ; }
          }
          # player sits E or W
          if (        $sitting[$i] == 'E' ) {
            if (     $Declarer[$i] == 'E') {
              EorWPlayerDeclaring ($i, $currentTop); continue ; } 
            elseif ( $Declarer[$i] == 'W') {
              EorWPardDeclaring ($i, $currentTop); continue ; }
            elseif ( $Declarer[$i] == 'N' or $Declarer[$i] == 'S') {
              EWdefending ($i, $currentTop); continue ; }
          }
          if (        $sitting[$i] == 'W' ) {
            if (     $Declarer[$i] == 'W') {
              EorWPlayerDeclaring ($i, $currentTop); continue ; } 
            elseif ( $Declarer[$i] == 'E') {
              EorWPardDeclaring ($i, $currentTop); continue ; }
            elseif ( $Declarer[$i] == 'N' or $Declarer[$i] == 'S') {
              EWdefending ($i, $currentTop); continue ; }
          }
        } # end of known declarer

Addition to the near bottom of js function recap(pair_id)
	d.write('<p>#Tops: ' +npos+ '<br>\n');
	d.write('MyAveHCP: ' +npos+ '&nbsp;&nbsp;&nbsp;PardAveHCP: ' +npos+ '<br>\n');
  d.write('MyDeclarerScore%: ' +npos+ '&nbsp;&nbsp;&nbsp;PartnersDeclarerScore%: ' +npos+ '<br>\n');
	d.write('DefenseScore%: ' +npos+ '&nbsp;&nbsp;&nbsp;%Defending: ' +npos+ '</p>\n');
