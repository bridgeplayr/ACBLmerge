/* This file MUST be used with ACBLmerge version 1.3.8RWG or later to 
   match new parameter lists for "isindy" plus the new EW args in 
	 boarddata. 
	 Version 6 
	   Adding #Tops, My%Score, Pard%Score, Def%Score, MyAveHCP, PardAveHCP, 
		 %Defending to func recap for enhanced summary
	 Version 7 
	   Modifying numColdTops to include 97%*$top as a cold top - when
	     scores are factored.  
	   Corrected func recap when identifying var declr for a doubled or 
		   redoubled contract where I incorrectly searched boarddata for '*' 
		   indicating a doubled contract, instead of searching for 'x'. 
		 Boarddata uses 'x' for double, whereas HTML converts it to '*'.
	   Added assigning declr = '' if PASSOUT or Not Played hand 
	 Version 8 
	   Again corrected func recap when identifying var declr for a doubled or 
		 redoubled contract where I unsuccessfully searched boarddata for '*' 
		 indicating a doubled contract.  Converted '*' to 'x'.  Actually tested
		 it.  Doh.
	 Version 9 
	 	 Corrected func recap for test for Mitchell EW pair to include a 
		 One-winner rover movement where all EW pairs sit EW, never NS, so
		 it appears to be a Mitchell movement.  This suppresses showing info
		 for the additional Howell movement cases which never occur.
	 Version 10 MUST be used with ACBLmerge version 2.10 and later.
	 	 Added field OLF to the recap table following the OL.
	 Version 11 increased winwidth.
*/
//jslint browser: true, vars: true, plusplus: true, continue: true 
"use strict";

function dumphand(hand,showsymb,vert) {
  var suitHTML = ['&spades;', '<span class="hs">&hearts;<\/span>',
		'<span class="ds">&diams;<\/span>', '&clubs;'];
  var suits = hand.split('.');
  var i, ss;
  for (i=0; i<4; i++) {
    if (showsymb) {
      if (suits[i].length === 0) { suits[i] = '-'; }
      suits[i] = suitHTML[i] + suits[i];
    }
  }
  if (vert) { ss = suits.join('<br>'); } else { ss = suits.join(' '); }
  return ss;
}
function playernameLookup(p, player_id) { // RG indy
  var i;
  for (i=0; i < p.length; i+= 3) {
    if (p[i] === player_id) { return [p[i+1]]; }
  }
  return [''];
}

function pairnameLookup(p, pair_id) {
  var i;
  for (i=0; i < p.length; i+= 3) {
    if (p[i] === pair_id) { return [p[i+1], p[i+2]]; }
  }
  return ['', ''];
}

function scoreLookup(bb, mptop, pair_id_nodir, dir, hasContracts, hasLeads, isindy) {
   var i;
   var ndataPerResult = (isindy ? 9 : 7) + 2 * hasContracts + 2 * hasLeads; // RWG indy & ETF & round & ole
   if (dir === 'N') {
     for (i=2; i < bb.length; i+= ndataPerResult) {
       if (bb[i] === pair_id_nodir) { return [bb[i-2], bb[i-1], bb[i+3] + 'E', bb[i+4], bb[i+5], bb[i+6], bb[i+7], bb[i+8]]; }
 			                                    // ns_score, mp_ns, ew_pair_id+'E', contr+res, ETF,    round,   OL,      ole
     }
     return [-1];
   }
   if (dir === 'E') {
     for (i=5; i < bb.length; i+= ndataPerResult) {
       if (bb[i] === pair_id_nodir) { return [bb[i-2], bb[i-1], bb[i-3] + 'N', bb[i+1], bb[i+2], bb[i+3], bb[i+4], bb[i+5]]; }
 		                                      // ew_score, mp_ew, ns_pair_id+'N', contr+res, ETF,     round,  OL,      ole 
     }
     return [-1];
   }
 
 	var player_id = pair_id_nodir ; // RWG indy
 	if ( isindy ) { // RWG indy
   	for (i=0; i < bb.length; i+= ndataPerResult) { // RWG indy
     	if (bb[i+2] === player_id) { return [bb[i],   bb[i+1], bb[i+3],  bb[i+6],    bb[i+7],    bb[i+8], bb[i+9], bb[i+10], bb[i+11], bb[i+12]]; }
 	  	// n_player_id                    ns_score,   mp_ns, pard_id(s), opp1_id(e), opp2_id(w), contr+res, ETF,   round,    OL,       ole 
     	if (bb[i+3] === player_id) { return [bb[i],   bb[i+1], bb[i+2],  bb[i+6],    bb[i+7],    bb[i+8], bb[i+9], bb[i+10], bb[i+11], bb[i+12]]; }
 	  	// s_player_id                    ns_score,   mp_ns, pard_id(n), opp1_id(e), opp2_id(w), contr+res, ETF,   round,    OL,       ole
     	if (bb[i+6] === player_id) { return [bb[i+4], bb[i+5], bb[i+7],  bb[i+2],    bb[i+3],    bb[i+8], bb[i+9], bb[i+10], bb[i+11], bb[i+12]]; }
 	  	// e_player_id                    ew_score,   mp_ew, pard_id(w), opp1_id(n), opp2_id(s), contr+res, ETF,   round,    OL,       ole
     	if (bb[i+7] === player_id) { return [bb[i+4], bb[i+5], bb[i+6],  bb[i+2],    bb[i+3],    bb[i+8], bb[i+9], bb[i+10], bb[i+11], bb[i+12]]; }
 	  	// w_player_id                    ew_score,   mp_ew, pard_id(e), opp1_id(n), opp2_id(s), contr+res, ETF,   round,    OL,       ole
   	}
 	} else { // must be Howell pairs
   // For Howell movement need to check both directions for pair number.
   	for (i=0; i < bb.length; i+= ndataPerResult) {
     	if (bb[i+2] === pair_id_nodir) { return [bb[i],   bb[i+1], bb[i+5],  bb[i+6],  bb[i+7], bb[i+8], bb[i+9], bb[i+10]]; }
 	  	// ns_pair_id                         ns_score,   mp_ns, ew_pair_id, contr+res, ETF,    round,   OL       ole 
     	if (bb[i+5] === pair_id_nodir) { return [bb[i+3], bb[i+4], bb[i+2],  bb[i+6],  bb[i+7], bb[i+8], bb[i+9], bb[i+10]]; }
 	  	// ew_pair_id                         ew_score,   mp_ew, ns_pair_id, contr+res, ETF,    round,   OL       ole 
 		}
 	}
   return [-1];
 
}

function showhideClass(checkboxid, cname) {
  // Show or hide elements with specified class name based on checkbox state.
  // IE8 does not support getElementsByClassName(). However this function is
  // only used for the iPhone specific format.
  var cb = document.getElementById(checkboxid);
  var disp = cb.checked ? '' : 'none';

  document.getElementById("ACBLmerge").getElementsByClassName(cname);
  
  var ids = document.getElementById("ACBLmerge").getElementsByClassName(cname);
  var i;
  
  for(i = 0; i < ids.length; i++) {
    ids[i].style.display = disp;
  }
}

function c1(hnum, west, north, east, south) {
  var w, d, title, css, leftpad, centerpad, marginpad;

  w = window.open('', '', 'width=600,height=720,scrollbars=yes');
  if (w.focus) { w.focus(); }
  d = w.document;

  title = 'Board ' + hnum + ' Cut-and-Paste Aid';
  css = '<style type="text/css">\n' +
    'body, h1 {\n' +
    '  font-family: Arial, Helvetica, sans-serif;\n' +
    '  font-size: 11pt;\n' +
    '  margin-top:    0.6em;\n' +
    '  margin-bottom: 0.4em;\n' +
    '}\n' +
    '.ds, .hs { color: red; }\n' +
    '.fill3x1 { width: 6em; }\n' +
    '<\/style>\n';
    
  d.write('<!DOCTYPE html>\n');
  d.write('<html lang="en">\n<head>\n');
  d.write('<meta http-equiv="Content-Type" content="text/html; charset=iso-8859-1">\n');
  d.write('<title>' + title +'<\/title>\n' + css + '<\/head>\n\n<body>\n\n');

  d.write('<h1>Horizontal North and South hands with and without suit symbols<\/h1>\n');
  d.write(dumphand(north,1,0) + '<br>' + dumphand(south,1,0) + '<br><br>');
  d.write(dumphand(north,0,0) + '<br>' + dumphand(south,0,0) + '<br>\n\n');

  d.write('<h1>Horizontal East and West hands with and without suit symbols<\/h1>\n');
  d.write(dumphand(east,1,0) + '<br>' + dumphand(west,1,0) + '<br><br>');
  d.write(dumphand(east,0,0) + '<br>' + dumphand(west,0,0) + '<br>\n\n');

  d.write('<h1>Bridgify ready format (West, North, East, South)<\/h1>\n');
  d.write(west + '<br>\n' + north + '<br>\n' + east + '<br>\n' + south + '<br>\n\n');
  
  d.write('<h1>Deal in 3x3 HTML table<\/h1>\n');
  d.write('<table><tr><td><\/td><td>' + dumphand(north,1,1) +
	  '<\/td><td><\/td><\/tr>');
  d.write('<tr><td>' + dumphand(west,1,1) + '<\/td><td><\/td><td>' +
	  dumphand(east,1,1) + '<\/td><\/tr>');
  d.write('<tr><td><\/td><td>' + dumphand(south,1,1) +
	  '<\/td><td><\/td><\/tr><\/table>\n\n');

  d.write('<h1>Compact preformatted deal without initial space<\/h1>\n');
  leftpad   = '            ';
  centerpad = '    ';
  d.write('<pre>\n');
  d.write(leftpad + dumphand(north,1,0) + '\n\n');
  d.write(dumphand(west,1,0) + centerpad + dumphand(east,1,0) + '\n\n');
  d.write(leftpad + dumphand(south,1,0) +'\n');
  d.write('<\/pre>\n\n');

  d.write('<h1>Compact preformatted deal with initial space<\/h1>\n');
  d.write('<pre>\n');
  marginpad = '    ';
  leftpad  = marginpad + leftpad;
  d.write(leftpad + dumphand(north,1,0) + '\n\n');
  d.write(marginpad + dumphand(west,1,0) + centerpad +
	  dumphand(east,1,0) + '\n\n');
  d.write(leftpad + dumphand(south,1,0) +'\n');
  d.write('<\/pre>\n\n');

  d.write('<h1>Vertical West and East hands in 3x1 HTML table<\/h1>\n');
  d.write('<table><tr><td>' + dumphand(west,1,1) +
	  '<\/td><td class="fill3x1"><\/td><td>' +
	  dumphand(east,1,1) + '<\/td><\/tr><\/table>\n\n');

  d.write('<h1>Vertical North and South hands in 3x1 HTML table<\/h1>\n');
  d.write('<table><tr><td>' + dumphand(north,1,1) +
	  '<\/td><td class="fill3x1"><\/td><td>' +
	  dumphand(south,1,1) + '<\/td><\/tr><\/table>\n\n');

  d.write('<\/body><\/html>');

  d.close();
}


function recap(pair_id) {
  var p = pairdata();
  var data = boarddata();
  var top = data[0], handix = data[1];
  var hasContracts = data[3], hasLeads = data[4], b = data[5], isindy = data[6]; // RWG new for indy games
  var tmp, oneSection;
  var contr, pardname, oppsnames, ETF, Olead, ole, declaring; // RWG indy & ETF & OLF
  var section, dir, isHowell, title_pair_id, title, pair_id_nodir, pairnames;
  var i, winwidth, w, d, ix, parenturl, parentjs, js, css;
  var bnum, round, pscore, nscore, pct, cname, cname1, cname2; // RWG round
  var psum = 0, nboards = 0, npos = 0, nneg = 0;
	var HCP = HCPdata();
  var p1HCP=0, p2HCP=0; // RWG HCP calc
	var NHCP=0, SHCP=0, EHCP=0, WHCP=0 ; // RWG HCP calc
	var aveNHCP=0, aveSHCP=0, aveEHCP=0, aveWHCP=0, ave1HCP, ave2HCP; 
  var declr ='';
  var p1numplayed = 0, p1declrmps = 0, p2numplayed = 0, p2declrmps = 0;
  var nplayed = 0, ndeclrmps = 0, splayed = 0, sdeclrmps = 0;
  var eplayed = 0, edeclrmps = 0, wplayed = 0, wdeclrmps = 0;
  var numdefended = 0, defendrmps = 0, numPOs = 0, POmps = 0; 
  var p1scr = 0, p2scr = 0, defscr = 0, POscr; // RWG score calc
  var nscr = 0, sscr = 0, escr = 0, wscr = 0; // RWG score calc
  var ndataPerResult = (isindy ? 9 : 7) + 2 * hasContracts + 2 * hasLeads; // RWG BDtop, OLF
  var topMpScores = [], topNSMpScore = [], topEWMpScore = [] ;
  var NSMpScores = [], NSpairs = [], EWMpScores = [], EWpairs = [];
  var j, handresults, currentdir = '?'; 
  var toplist = '' ;
  var numtops = 0, numcoldtops = 0;
  var suit, suitHTML, leadFlag, leadClass, rs, evtpct;
  // var astyle = options().americanstyle;
  var tricks, americanstyle = options().americanstyle;
  
  tmp = b[0][2].charCodeAt(0);
  oneSection = (tmp >= 48 && tmp < 59);

  tmp = pair_id.charCodeAt(1);
  section = pair_id.substr(0, (tmp >= 48 && tmp < 59) ? 1 : 2);

  tmp = pair_id.charAt(pair_id.length-1);
  isHowell = (tmp !== 'N' && tmp !== 'E');
  if (!isHowell) { dir = tmp; } else { dir = ''; }

  title_pair_id = pair_id.substring(section.length, pair_id.length - (isHowell ? 0 : 1));
    
  title = 'Recap for ' + (isindy ? 'player ' : 'pair ') + title_pair_id; // RWG indy
  if (!isHowell) { title += (dir === 'N' ? ' North-South' : ' East-West'); }
  if (!oneSection) { title += ' (Section ' + section + ')'; }

  pairnames = pairnameLookup(p, pair_id);

  winwidth = 750;
  
  if (hasContracts) { winwidth += 80; }
  // if (hasLeads) { winwidth += 30; }
  if (hasLeads) { winwidth += 100; } // RWG OLF
  if (isindy) { winwidth += 150; } //RWG
  w = window.open('', '', 'width=' + winwidth + ',height=860,scrollbars=yes');
  if (w.focus) { w.focus(); }
  d = w.document;
  
  parenturl = window.location.origin + window.location.pathname;
    
  js = '<' + 'script type="text/javascript">\n' +    'function gotobnum(url, bnum) {\n' +
    '  var urlbnum = url + "#board_results" + bnum;\n' +
    '  window.open(urlbnum, url);\n' +
    '}\n' +
    '<\/script>\n';
  
  css = '<style type="text/css">\n' +
    'body, h1 {\n' +
    '  font-size: 11pt;\n' +
    '  margin-top:    0.6em;\n' +
    '  margin-bottom: 0.4em;\n' +
    '}\n' +
    '.center { text-align: center; }\n' +
    '.right { text-align: right; }\n' +
    '.ds, .hs { color: red; }\n' +
    '.results { border-spacing: 1em 0em; }\n' +
    '.results thead { font-weight: bold; }\n' +
    '.bnum { color: blue; }\n' +
    '.bnum:hover { background-color: yellow; text-decoration: underline; }\n' +
    '.top    { background-color: #80FF80; }\n' +
    '.top30  { background-color: #C0FFC0; }\n' +
    '.middle { background-color: white; }\n' +
    '.bottom { background-color: #FF8080; }\n' +
    '.bot30  { background-color: #FFC0C0; }\n' +
    '.opplead { background-color: #FFFFAA; border: solid #606060 1px; padding-left: 1px; padding-right: 1px; }\n' +
    '.badlead { background-color: #FFC0C0; border: solid #606060 1px; padding-left: 1px; padding-right: 1px; }\n'  +
    '<\/style>\n';

  d.write('<!DOCTYPE html>\n');
  d.write('<html lang="en">\n<head>\n');
  d.write('<meta http-equiv="Content-Type" content="text/html; charset=iso-8859-1">\n');
  d.write('<meta http-equiv="Content-Style-Type" content="text/css">\n');
  d.write('<meta http-equiv="Content-Script-Type" content="text/javascript">\n');  
  d.write('<title>' + title +'<\/title>\n\n' + js + '\n' + css + '<\/head>\n<body>\n\n');

  d.write('<h1 class="center">' + title + '<br>' + pairnames[0] + (isindy ? '' : ' &amp; ' + pairnames[1]) + '<\/h1>\n\n'); // RWG
  
  // Generate results for each board
  d.write('<table class="results">\n');
	if (isindy) { // RWG indy - add 'Pard' field to header
  	d.write('<thead><tr><td>Bd<\/td><td>Rnd<\/td><td class="left">Pard<\/td><td class="right">Plus<\/td><td class="right">Minus<\/td><td class="right">Pts<\/td><td class="right">Pct<\/td>'); // RWG indy & round
	} else {
		if (hasContracts) {
  		d.write('<thead><tr><td>Bd<\/td><td>Rnd<\/td><td class="right">Plus<\/td><td class="right">Minus<\/td><td class="right">Pts<\/td><td class="right">Pct<\/td>'); // RWG round
		} else {
  		d.write('<thead><tr><td>Bd<\/td><td class="right">Plus<\/td><td class="right">Minus<\/td><td class="right">Pts<\/td><td class="right">Pct<\/td>');
		}
	}
  if (hasContracts) { d.write('<td>Contract<\/td>'); }
  if (hasContracts) { d.write('<td>ETF<sup>1<\/sup><\/td>'); } // RWG ETF
  if (hasLeads) { 
		d.write('<td>Ld<\/td>'); 
		d.write('<td>OLF<sup>2<\/sup><\/td>'); // RWG OLF
	}
  d.write('<td>Opponents<\/td><\/tr><\/thead>\n');
  d.write('<tbody>\n');

  pair_id_nodir = pair_id;
  if (!isHowell)  { pair_id_nodir = pair_id_nodir.substr(0,pair_id_nodir.length-1); }
  if (oneSection) { pair_id_nodir = pair_id_nodir.substr(section.length); }
  
  for (i=0; i < handix.length; i++) {
    bnum = handix[i];
		handresults = Object.values(b[i]); // convert object b[i] into an array

    rs = scoreLookup(b[i], top, pair_id_nodir, dir, hasContracts, hasLeads, isindy); // RWG indy
// indy==1      rs = [ [bb[i+4], bb[i+5],    bb[i+7],    bb[i+2],    bb[i+3],   bb[i+8], bb[i+9] ]   
// assume player=e   [ ew_score,   mp_ew, pard_id(w), opp1_id(n), opp2_id(s), contr+res, ETF,OL  ] RWG indy 
// indy==0      rs = [ [bb[i],   bb[i+1],    bb[i+2],                           bb[i+6], bb[i+7] ]   
// assume pair=ns    [ ns_score,   mp_ns, ew_pair_id,                         contr+res, ETF,OL  ] RG pairs 
    if (rs[0] === -1) { continue; }

    for (j=0; j < handresults.length; j+= ndataPerResult) {
      NSMpScores.push(handresults[j+1]); // list of NS mtchpts
      NSpairs.push(handresults[j+2]);     // list of NS pair numbers
      EWMpScores.push(handresults[j+4]); // list of EW mtchpts
      EWpairs.push(handresults[j+5]);     // list of EW pair numbers
    }

    // if Howell, determine direction for this hand (= currentdir)
    if (isHowell) {
      if (NSpairs.indexOf(title_pair_id) != -1) { // this pair sat NS for this board
        currentdir = "N";
      }
      else if (EWpairs.indexOf(title_pair_id) != -1) { // this pair sat EW for this board 
        currentdir = "E";
      }
      else { currentdir ="?";} // shouldn't happen
    }

		// find top each dir
		topNSMpScore = Math.max.apply(null,NSMpScores);
    topEWMpScore = Math.max.apply(null,EWMpScores);

    // count HCPs & tops
    if      (dir == 'N' || currentdir == 'N') { 
      NHCP  += HCP[((bnum-1) * 4)];     // N
      SHCP  += HCP[((bnum-1) * 4) + 1]; // S
			if (rs[1] == topNSMpScore) {
        numtops++; toplist += bnum+","; if (rs[1] >= 0.97*top) {numcoldtops++;}
      }
    }
    else if (dir == 'E' || currentdir == 'E') { 
      EHCP  += HCP[((bnum-1) * 4) + 2]; // E
      WHCP  += HCP[((bnum-1) * 4) + 3]; // W
			if (rs[1] == topEWMpScore) {
        numtops++; toplist += bnum+","; if (rs[1] >= 0.97*top) {numcoldtops++;}
      }
    }

    NSMpScores = []; // reinitialize after 'push'
    EWMpScores = [];
    NSpairs    = [];
    EWpairs    = [];

   	oppsnames  = isindy ? playernameLookup(p, section + rs[3]) + ' - ' + playernameLookup(p, section + rs[4]) : 
			                      pairnameLookup(p, section + rs[2]) ; //RWG indy
		pardname  = playernameLookup(p, section + rs[2]) ; // RWG indy 

    if (typeof rs[0] === 'number') {
      if (rs[0] >= 0) { pscore = rs[0]; nscore = ''; npos++; }
      else { nscore = -rs[0]; pscore = ''; nneg++; }
    }
    else {
      if (rs[0] === "AVE-") { pscore = ''; nscore = rs[0]; nneg++; }
      else if (rs[0] === "AVE+") { pscore = rs[0]; nscore = ''; npos++; }
      else { pscore = rs[0]; nscore = rs[0]; }
    }

    pct = (undefined !== top) ? 100 * rs[1] / top : undefined;
    psum += pct; nboards++;
		if (!isindy) { // RWG indy    
			if (oneSection) { oppsnames = pairnameLookup(p, pair_id.substr(0,section.length) + rs[2]); }
    	else            { oppsnames = pairnameLookup(p, rs[2]); }
		}

    cname = pct >= 99 ? 'top' : pct >= 70.0 ? 'top30' : pct <= 1.0 ? 'bottom' :
      pct <= 30.0 ? 'bot30' : 'middle';

    parentjs = "gotobnum('" + parenturl + "', " + bnum + ");";

		round = isindy ? rs[6+hasContracts] : rs[4+hasContracts]; // RWG round - precedes 'Olead'

		// RWG indy & round
    d.write('<tr><td class="bnum" onclick="'+ parentjs + '">' + bnum + '<\/td>' + 
(hasContracts ? '<td class="left">' + round + '<\/td>':'') + 
			(isindy ? '<td class="left">'  + pardname + '<\/td>': '') + 
			          '<td class="right">' + pscore + '<\/td>' + 
			          '<td class="right">' + nscore + '<\/td>' + 
			          '<td class="right">' + rs[1].toFixed(2) + '<\/td>' + 
			          '<td class="right ' + cname + '">' + ((pct === undefined) ? '' : pct.toFixed(2)) + '<\/td>');

		contr = isindy ? rs[5] : rs[3]; // RWG indy - below subbed 'contr' for 'rs[3]'
    if (hasContracts) {
      if (contr === 'PASS') { d.write('<td>' + 'Pass Out' + '<\/td>'); declr = ''; numPOs++; POmps += rs[1];}
      else if (contr === '') { d.write('<td>' + 'Missing' + '<\/td>'); declr = '';}
      else {
				contr = contr.replace(/\*/g,'x') ;
        if (contr.substr(3,1) == 'x') { // redoubled contract 4Dxx N -2
          declr = contr.substr(5,1);
        } else if (contr.substr(2,1)  == 'x') { // doubled contract 3Hx W -1
          declr = contr.substr(4,1);
				} else {
          declr = contr.substr(3,1);
        }
        suit = contr.substr(1,1);
        if (suit === 'N') { suitHTML = 'N'; }
        else if (suit === 'S') { suitHTML = '&spades;'; }
        else if (suit === 'H') { suitHTML = '<span class="hs">&hearts;</span>'; }
        else if (suit === 'D') { suitHTML = '<span class="ds">&diams;</span>'; }
        else if (suit === 'C') { suitHTML = '&clubs;'; }
        if (americanstyle) {
          d.write('<td>' + contr.substr(0,1) + suitHTML);
          if ( contr.substr(contr.length-3,1) === ' ' ) { 
            if ( contr.substr(contr.length-2,1) === '-' ) { 
              d.write(contr.substr(2,contr.length-2) + '<\/td>');
            }
            else {
              tricks = parseInt(contr.substr(0,1),10) + parseInt(contr.substr(contr.length-1,1),10);
              d.write(contr.substr(2,contr.length-4) + tricks + '<\/td>');
            }
          }
          else {
            d.write(contr.substr(2,contr.length-2) + ' ' + contr.substr(0,1) + '<\/td>');
          }
        }
        else {
          d.write('<td>' + contr.substr(0,1) + suitHTML + contr.substr(2,contr.length-2) + '<\/td>');
        }
      }
			// count hands played & allocate mtchpts
      if      ((declr == 'N') && (dir == 'N' || currentdir == 'N')) {nplayed++; ndeclrmps += rs[1];}
      else if ((declr == 'S') && (dir == 'N' || currentdir == 'N')) {splayed++; sdeclrmps += rs[1];}
      else if ((declr == 'E' || declr == 'W') && (dir == 'N' || currentdir == 'N')) {numdefended++; defendrmps += rs[1];}
      else if ((declr == 'E') && (dir == 'E' || currentdir == 'E')) {eplayed++; edeclrmps += rs[1];}
      else if ((declr == 'W') && (dir == 'E' || currentdir == 'E')) {wplayed++; wdeclrmps += rs[1];}
      else if ((declr == 'N' || declr == 'S') && (dir == 'E' || currentdir == 'E')) {numdefended++; defendrmps += rs[1];}

		  // ETF
			ETF = isindy ? rs[5+hasContracts] : rs[3+hasContracts]; // RWG ETF, rs index is one less than OLead index 
    	d.write('<td class="center">' + ETF + '<\/td>');
		}

		// old Olead = isindy ? rs[5+hasContracts] : rs[3+hasContracts]; // RWG indy - below subbed 'Olead' for 'rs[3+hasContracts]'
		// new Olead after adding ETF
		Olead = isindy ? rs[7+hasContracts] : rs[5+hasContracts]; // RWG indy - below subbed 'Olead' for 'rs[3+hasContracts]'

		// new ole
		ole		= isindy ? rs[8+hasContracts] : rs[6+hasContracts]; // RWG ole - follows 'Olead' 
		declaring =
			((dir === 'N' || currentdir === 'N') && (declr === 'N' || declr === 'S')) ||
			((dir === 'E' || currentdir === 'E') && (declr === 'E' || declr === 'W'));
		// invert ole if title_pair is declaring, otherwise leave negative (defending)
		if (ole !== "?" && declaring) {
			ole = String(-Number(ole));
		}

    if (hasLeads) {
      // if (Olead.length === 0) { d.write('<td><\/td>'); }
      if (Olead.length === 0) {    d.write('<td><\/td><td><\/td>'); } // add ole
      else {
        suit = Olead.substr(0,1);
        if (suit === 'S') { suitHTML = '&spades;'; }
        else if (suit === 'H') { suitHTML = '<span class="hs">&hearts;</span>'; }
        else if (suit === 'D') { suitHTML = '<span class="ds">&diams;</span>'; }
        else if (suit === 'C') { suitHTML = '&clubs;'; }
        if (Olead.length === 2) {
          d.write('<td>' + suitHTML + Olead.substr(1,1) + '<\/td>');
          d.write('<td>' + ole + '<\/td>'); // add ole
        }
        else {
          leadFlag = Olead.substr(2,1);
          if (leadFlag === '=') { leadClass = 'opplead'; }
          else if (leadFlag === '?') { leadClass = 'badlead'; }
          d.write('<td><span class="' + leadClass + '">' + suitHTML +
            Olead.substr(1,1) + '<\/span><\/td>');
          d.write('<td>' + ole + '<\/td>'); // ole = '?' in this case
        }
      }
    }
    d.write('<td>' + oppsnames + '<\/td><\/tr>\n');
  }
  
  d.write('<\/tbody>\n');
  d.write('<\/table>\n\n');
  
  evtpct = psum / nboards;
  d.write('<p>Session: ' + evtpct.toFixed(2) + '%&nbsp;&nbsp;&nbsp;Plus Scores: ' + npos  +
    '&nbsp;&nbsp;&nbsp;Minus Scores: ' + nneg + '</p>\n');

  // Summary table 
  if (hasContracts && !isindy) {

    d.write('<table class="results">\n');
    d.write('<tr><th colspan="2">Game Summary<\/th><\/tr>\n');
    d.write('<tbody>\n');

		// Num played; #Tops; #coldTops
    d.write('<tr><td> Played ' +nboards+ ' hands.<\/td><td>#Shared Tops = ' +numtops+ '&nbsp;&nbsp;&nbsp;&nbsp;#Cold Tops = ' +numcoldtops+ '<\/td><tr>\n');

		// Num defended; Defense score
    if (numdefended > 0 ) {defscr = (100*defendrmps) / (top * numdefended);}
    else {defscr = 0;}
    cname = defscr >= 70 ? 'top' : defscr >= 60.0 ? 'top30' : defscr <= 30.0 ? 'bottom' :
      defscr <= 40.0 ? 'bot30' : 'middle';
    d.write('<tr><td> Defended ' +numdefended+ ' hands<\/td><td> Defense Score = <span class="' +cname+ '">' +defscr.toFixed(2)+ '<\/span>%<\/td><\/tr>\n');

    // PASSOUTs
    if (numPOs > 0) { // not common
      POscr  = (100*POmps) / (top * numPOs);
      cname = POscr >= 70 ? 'top' : POscr >= 60.0 ? 'top30' : POscr <= 30.0 ? 'bottom' :
        POscr <= 40.0 ? 'bot30' : 'middle';
      d.write('<tr><td> Passed Out = ' +numPOs+ ' hands<\/td><td> Passout Score = <span class="' +cname+ '">' +POscr.toFixed(2)+ '<\/span>%<\/td><\/tr>\n');
    }

		// separate Player summaries
    d.write('<tr><td>&nbsp;<\/td><td>&nbsp;<\/td><\/tr>\n');
    d.write('<tr><th style="text-align: left">' +pairnames[0]+ '<\/th><th style="text-align: left">' +pairnames[1]+ '<\/th><\/tr>\n');

    // AVE HCPs & Declr score
    if (dir == 'N' || EHCP == 0) { // NS Mitchell, or stationary Howell
      aveNHCP = NHCP / nboards;
      aveSHCP = SHCP / nboards;
      d.write('<tr><td> Ave HCP = ' +aveNHCP.toFixed(2) + '<\/td><td>Ave HCP = ' +aveSHCP.toFixed(2) + '<\/td><\/tr>\n');

      if (nplayed > 0 ) {p1scr  = (100*ndeclrmps) / (top * nplayed);}
      else {p1scr = 0;}
      if (splayed > 0 ) {p2scr  = (100*sdeclrmps) / (top * splayed);}
      else {p2scr = 0;}
      cname1 = p1scr >= 70 ? 'top' : p1scr >= 60.0 ? 'top30' : p1scr <= 30.0 ? 'bottom' :
        p1scr <= 40.0 ? 'bot30' : 'middle';
      cname2 = p2scr >= 70 ? 'top' : p2scr >= 60.0 ? 'top30' : p2scr <= 30.0 ? 'bottom' :
        p2scr <= 40.0 ? 'bot30' : 'middle';
      d.write('<tr><td> declared ' +nplayed+ ' hands<\/td><td> declared ' +splayed+ ' hands<\/td><\/tr>\n');
			d.write('<tr><td> Declarer Score = <span class="'  +cname1+ '">' +p1scr.toFixed(2)+ 
	 '<\/span>%<\/td><td> Declarer Score = <span class="'  +cname2+ '">' +p2scr.toFixed(2)+ 
   '<\/span>%<\/td><\/tr>\n');

    } else if (dir == 'E' || NHCP ==0) { // Ver 9: EW Mitchell, or rover with EW pairs never sitting NS
      aveEHCP = EHCP / nboards;
      aveWHCP = WHCP / nboards;
      d.write('<tr><td> Ave HCP = ' +aveEHCP.toFixed(2) + '<\/td><td>Ave HCP = ' +aveWHCP.toFixed(2) + '<\/td><\/tr>\n');

      if (eplayed > 0 ) {p1scr  = (100*edeclrmps) / (top * eplayed);}
      else {p1scr = 0;}
      if (wplayed > 0 ) {p2scr  = (100*wdeclrmps) / (top * wplayed);}
      else {p2scr = 0;}
      cname1 = p1scr >= 70 ? 'top' : p1scr >= 60.0 ? 'top30' : p1scr <= 30.0 ? 'bottom' :
        p1scr <= 40.0 ? 'bot30' : 'middle';
      cname2 = p2scr >= 70 ? 'top' : p2scr >= 60.0 ? 'top30' : p2scr <= 30.0 ? 'bottom' :
        p2scr <= 40.0 ? 'bot30' : 'middle';
      d.write('<tr><td> declared ' +eplayed+ ' hands<\/td><td> declared ' +wplayed+ ' hands<\/td><\/tr>\n');
			d.write('<tr><td> Declarer Score = <span class="'  +cname1+ '">' +p1scr.toFixed(2)+ 
	 '<\/span>%<\/td><td> Declarer Score = <span class="'  +cname2+ '">' +p2scr.toFixed(2)+ 
   '<\/span>%<\/td><\/tr>\n');

    // Player summaries for each of 3 possible Howell seating scenarios
    } else if (dir == '' && EHCP != 0) { // Howell, not stationary
      // case 1 - p1 sat N+E; p2 sat S+W
      ave1HCP = (NHCP+EHCP) / nboards;
      ave2HCP = (SHCP+WHCP) / nboards;
      // d.write('<tr><th colspan="2">If p1 sat N+E & p2 sat S+W<\/th><\/tr>\n');
			d.write('<tr><th>If sat N+E<\/th><th>If sat S+W<\/th><\/tr>\n');
      d.write('<tr><td> Ave HCP = ' +ave1HCP.toFixed(2) + '<\/td><td>Ave HCP = ' +ave2HCP.toFixed(2) + '<\/td><\/tr>\n');

      p1numplayed = nplayed + eplayed;
      if (nplayed > 0 || eplayed > 0) {p1scr  = (100*(ndeclrmps+edeclrmps)) / (top * (nplayed+eplayed));}
      else {p1scr = 0;}
      p2numplayed = splayed + wplayed;
      if (splayed > 0 || wplayed > 0) {p2scr  = (100*(sdeclrmps+wdeclrmps)) / (top * (splayed+wplayed));}
      else {p2scr = 0;}
      cname1 = p1scr >= 70 ? 'top' : p1scr >= 60.0 ? 'top30' : p1scr <= 30.0 ? 'bottom' :
        p1scr <= 40.0 ? 'bot30' : 'middle';
      cname2 = p2scr >= 70 ? 'top' : p2scr >= 60.0 ? 'top30' : p2scr <= 30.0 ? 'bottom' :
        p2scr <= 40.0 ? 'bot30' : 'middle';
      d.write('<tr><td> declared ' +p1numplayed+ ' hands<\/td><td> declared ' +p2numplayed+ ' hands<\/td><\/tr>\n');
			d.write('<tr><td> Declarer Score = <span class="'  +cname1+ '">' +p1scr.toFixed(2)+ 
	 '<\/span>%<\/td><td> Declarer Score = <span class="'  +cname2+ '">' +p2scr.toFixed(2)+ 
   '<\/span>%<\/td><\/tr>\n');

     // case 2 - p1 sat N+W; p2 sat S+E
      ave1HCP = (NHCP+WHCP) / nboards;
      ave2HCP = (SHCP+EHCP) / nboards;
      d.write('<tr><th>If sat N+W<\/th><th>If sat S+E<\/th><\/tr>\n');
      d.write('<tr><td> Ave HCP = ' +ave1HCP.toFixed(2) + '<\/td><td>Ave HCP = ' +ave2HCP.toFixed(2) + '<\/td><\/tr>\n');

      p1numplayed = nplayed + wplayed;
      if (nplayed > 0 || wplayed > 0) {p1scr  = (100*(ndeclrmps+wdeclrmps)) / (top * (nplayed+wplayed));}
      else {p1scr = 0;}
      p2numplayed = splayed + eplayed;
      if (splayed > 0 || eplayed > 0) {p2scr  = (100*(sdeclrmps+edeclrmps)) / (top * (splayed+eplayed));}
      else {p2scr = 0;}
      cname1 = p1scr >= 70 ? 'top' : p1scr >= 60.0 ? 'top30' : p1scr <= 30.0 ? 'bottom' :
        p1scr <= 40.0 ? 'bot30' : 'middle';
      cname2 = p2scr >= 70 ? 'top' : p2scr >= 60.0 ? 'top30' : p2scr <= 30.0 ? 'bottom' :
        p2scr <= 40.0 ? 'bot30' : 'middle';
      d.write('<tr><td> declared ' +p1numplayed+ ' hands<\/td><td> declared ' +p2numplayed+ ' hands<\/td><\/tr>\n');
			d.write('<tr><td> Declarer Score = <span class="'  +cname1+ '">' +p1scr.toFixed(2)+ 
	 '<\/span>%<\/td><td> Declarer Score = <span class="'  +cname2+ '">' +p2scr.toFixed(2)+ 
   '<\/span>%<\/td><\/tr>\n');

      // case 3 - p1 sat W+S; p2 sat E+N -- impossible case: p1 must sit N or E when entering player number;
			// & p2 must sit S or W when entering player number

      // case 4 - p1 sat E+S; p2 sat W+N
      ave1HCP = (EHCP+SHCP) / nboards;
      ave2HCP = (WHCP+NHCP) / nboards;
      d.write('<tr><th>If sat E+S<\/th><th>If sat W+N<\/th><\/tr>\n');
      d.write('<tr><td> Ave HCP = ' +ave1HCP.toFixed(2) + '<\/td><td>Ave HCP = ' +ave2HCP.toFixed(2) + '<\/td><\/tr>\n');

      p1numplayed = eplayed + splayed;
      if (eplayed > 0 || splayed > 0) {p1scr  = (100*(edeclrmps+sdeclrmps)) / (top * (eplayed+splayed));}
      else {p1scr = 0;}
      p2numplayed = wplayed + nplayed;
      if (wplayed > 0 || nplayed > 0) {p2scr  = (100*(wdeclrmps+ndeclrmps)) / (top * (wplayed+nplayed));}
      else {p2scr = 0;}
      cname1 = p1scr >= 70 ? 'top' : p1scr >= 60.0 ? 'top30' : p1scr <= 30.0 ? 'bottom' :
        p1scr <= 40.0 ? 'bot30' : 'middle';
      cname2 = p2scr >= 70 ? 'top' : p2scr >= 60.0 ? 'top30' : p2scr <= 30.0 ? 'bottom' :
        p2scr <= 40.0 ? 'bot30' : 'middle';
      d.write('<tr><td> declared ' +p1numplayed+ ' hands<\/td><td> declared ' +p2numplayed+ ' hands<\/td><\/tr>\n');
			d.write('<tr><td> Declarer Score = <span class="'  +cname1+ '">' +p1scr.toFixed(2)+ 
	 '<\/span>%<\/td><td> Declarer Score = <span class="'  +cname2+ '">' +p2scr.toFixed(2)+ 
   '<\/span>%<\/td><\/tr>\n');

      // case 5 - stationary NS: p1 sat N; p2 sat S [comprehended by Mitchell 'NS': EHCP=0]
      // case 6 - Rover; EW never sit NS:           [comprehended by Mitchell 'EW': NHCP=0]
    }
    d.write('<\/tbody>\n');
    d.write('<\/table>\n\n');

//    d.write('<p><sup>1<\/sup> ETF is the Extra Trick Factor: the number of tricks declarer took greater or<\/p><p>fewer than the number computed by Bo Haglund\'s Double Dummy program.<\/p>\n');
//    d.write('<p><sup>2<\/sup> OLF is the Opening-Lead factor:<\/p>\n');
//    d.write('<p><sup>2<\/sup>  Negative => trick disadvantage from OL for defenders<\/p>\n');
//		d.write('<p><sup>2<\/sup>  Positive => trick advantage from OL for declarer<\/p>\n');
//		d.write('<p><sup>2<\/sup>  Zero = optimal opening lead<\/p>\n');
//
	}
			d.write('<div style="margin-top: 1em; line-height: 1.3;">' +
				'<div><strong>ETF<sup>1</sup></strong> = Extra Trick Factor: the number of tricks declarer took greater or fewer than the number computed by Bo Haglund\\\'s Double Dummy program.</div>' +
				'<div style="margin-top: 0.6em;"><strong>OLF<sup>2</sup></strong> = Opening-Lead Factor:</div>' +
				'<ul style="margin-top: 0.2em; margin-bottom: 0; margin-left: 1.5em; padding-left: 0.5em;">' +
					'<li>Negative -> trick disadvantage for defenders from a suboptimal opening lead</li>' +
					'<li>Positive -> trick advantage for declarer from a suboptimal opening lead</li>' +
					'<li>Zero -> optimal opening lead</li>' +
				'</ul>' +
			'</div>');
			
			d.write('<\/body><\/html>');

			d.close();
}


