<?php
header('Content-Type: text/html');

$periods = array("M","A","E");
$period = strtoupper($_REQUEST['p']);
// to stop processing if parameters aren't passed
if ((!isset($_REQUEST['d'])) || ($_REQUEST['d']=="") || (!isset($_REQUEST['p'])) || ($_REQUEST['p']=="") || (!in_array(strtoupper($_REQUEST['p']), $periods))) {
    echo "<H1>Invalid parameters.</H1>";
} else {
  $dateFromEPC = $_REQUEST['d'];
  $dateParts = explode(".", $dateFromEPC);
  $basenameFormat = "ymd"; //adjust the format for your situation [2010/09/100911] e.g.
  $datePathYrMonth = "Y/m/"; //adjust the format for your situation [2010/09/100911] e.g.
		                                   // mktime(hour,minute,second,month,day,year,is_dst)
  $basename= date($basenameFormat,  mktime(0,0,0, $dateParts[0], $dateParts[1], $dateParts[2])) . $period;
  $YrMonth = date($datePathYrMonth, mktime(0,0,0, $dateParts[0], $dateParts[1], $dateParts[2]));
	chdir ("$YrMonth");

	$htmfiles = glob("*.{HTM,htm}",GLOB_BRACE) ;

		// find the htm files matching today's date
	$n = 0 ;
	foreach ($htmfiles as $file) {
		if (! strncmp ($file,$basename,7) ) {
			$matches[$n]=$file;
			$n++ ;
		}
	}
	$nmatches = count($matches);
//	echo "found $nmatches matches" . "<br>";

	// if more than 1 match, find the "lowest" filename sorting only the 
	// first 8 chars
	if ( $nmatches == 1 ) {
		header('Content-Type: text/html');
		header('Location: '.$YrMonth.$matches[0]); // summary
	} elseif ( $nmatches > 1 ) {
		sort ($matches,2) ; // sort strings
		header('Content-Type: text/html');
		header('Location: '.$YrMonth.$matches[0]); // summary
	} else { // $nmatches == 0 no matches
		if ( mktime(0,0,0, date("m"), date("d"), date("Y") ) < mktime(0,0,0, $dateParts[0], $dateParts[1], $dateParts[2]) ) {
			echo "<H2>My crystal ball is cloudy.  Wait a bit for this future event.</H2>";
		} else {
   		echo "<H1>Summary for this date not found.</H1>";
		}
	}
	exit() ; // no need to continue
}
?> 
