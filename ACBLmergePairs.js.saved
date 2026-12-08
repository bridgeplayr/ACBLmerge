/* This file MUST be used with ACBLmerge version 1.3.8RWG or later to 
   match new parameter lists for "isindy" plus the new EW args in 
	 boarddata. */
/*jslint browser: true, vars: true, plusplus: true, continue: true */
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

/* function flipSpecialScore(str) {
  if (str === 'AVE+') { return 'AVE-'; }
  if (str === 'AVE-') { return 'AVE+'; }
  var ix = str.indexOf('|');
  if (ix === -1) { return str; }
  return str.substr(ix+1,str.length-ix-1) + '|' + str.substr(0,ix);
} RG */
/* This file must be used with ACBLmerge.pl version 1.4.1RWG or later */

function scoreLookup(bb, mptop, pair_id_nodir, dir, hasContracts, hasLeads, isindy) {
  var i;
/* var ndataPerResult = 4 + hasContracts + hasLeads; RG */
/*  var ndataPerResult = (isindy ? 8 : 6) + 2 * hasContracts + hasLeads; // RWG indy & ETF */
  var ndataPerResult = (isindy ? 9 : 7) + 2 * hasContracts + hasLeads; // RWG indy & ETF & round
  if (dir === 'N') {
    /* for (i=2; i < bb.length; i+= ndataPerResult) {
      if (bb[i] === pair_id_nodir) { return [bb[i-2], bb[i-1], bb[i+1] + 'E', bb[i+2], bb[i+3]]; }
    } RG */
    for (i=2; i < bb.length; i+= ndataPerResult) {
      if (bb[i] === pair_id_nodir) { return [bb[i-2], bb[i-1], bb[i+3] + 'E', bb[i+4], bb[i+5], bb[i+6], bb[i+7]]; }
			                                    /* ns_score, mp_ns, ew_pair_id+'E', contr+res, ETF,    round   OL   */
    }
    return [-1];
  }
  if (dir === 'E') {
    /* for (i=3; i < bb.length; i+= ndataPerResult) {
      if (bb[i] === pair_id_nodir) {
        if (typeof(bb[i-3]) === 'number') {
          return [-bb[i-3], (mptop === undefined) ? -bb[i-2] : mptop - bb[i-2], bb[i-1] + 'N', bb[i+1], bb[i+2]];    
        }
        return [bb[i-3], mptop - bb[i-2], bb[i-1] + 'N', bb[i+1], bb[i+2]];
      }
    } RG */
    for (i=5; i < bb.length; i+= ndataPerResult) {
      if (bb[i] === pair_id_nodir) { return [bb[i-2], bb[i-1], bb[i-3] + 'N', bb[i+1], bb[i+2], bb[i+3], bb[i+4]]; }
		                                     /* ew_score, mp_ew, ns_pair_id+'N', contr+res,  ETF,     round   OL   RG */
    }
    return [-1];
  }

	var player_id = pair_id_nodir ; // RWG indy
	if ( isindy ) { // RWG indy
  	for (i=0; i < bb.length; i+= ndataPerResult) { // RWG indy
    	if (bb[i+2] === player_id) { return [bb[i],   bb[i+1], bb[i+3], bb[i+6], bb[i+7], bb[i+8], bb[i+9], bb[i+10], bb[i+11]]; }
	  	/* n_player_id                    ns_score,   mp_ns, pard_id(s), opp1_id(e), opp2_id(w), contr+res, ETF, round,OL RWG */
    	if (bb[i+3] === player_id) { return [bb[i],   bb[i+1], bb[i+2], bb[i+6], bb[i+7], bb[i+8], bb[i+9], bb[i+10], bb[i+11]]; }
	  	/* s_player_id                    ns_score,   mp_ns, pard_id(n), opp1_id(e), opp2_id(w), contr+res, ETF, round,OL RWG */
    	if (bb[i+6] === player_id) { return [bb[i+4], bb[i+5], bb[i+7], bb[i+2], bb[i+3], bb[i+8], bb[i+9], bb[i+10], bb[i+11]]; }
	  	/* e_player_id                    ew_score,   mp_ew, pard_id(w), opp1_id(n), opp2_id(s), contr+res, ETF, round,OL RWG */
    	if (bb[i+7] === player_id) { return [bb[i+4], bb[i+5], bb[i+6], bb[i+2], bb[i+3], bb[i+8], bb[i+9], bb[i+10], bb[i+11]]; }
	  	/* w_player_id                    ew_score,   mp_ew, pard_id(e), opp1_id(n), opp2_id(s), contr+res, ETF, round,OL RWG */
  	}
	} else { // must be Howell pairs
  /* For Howell movement need to check both directions for pair number. */
  	for (i=0; i < bb.length; i+= ndataPerResult) {
    	if (bb[i+2] === pair_id_nodir) { return [bb[i],   bb[i+1], bb[i+5], bb[i+6], bb[i+7], bb[i+8], bb[i+9]]; }
	  	/* ns_pair_id                         ns_score,   mp_ns, ew_pair_id, contr+res, ETF,   round,  OL  RG */
    	if (bb[i+5] === pair_id_nodir) { return [bb[i+3], bb[i+4], bb[i+2], bb[i+6], bb[i+7], bb[i+8], bb[i+9]]; }
	  	/* ew_pair_id                           ew_score, mp_ew, ns_pair_id, contr+res, ETF,   round,  OL  RG */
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

  w = window.open('', '', 'width=480,height=720,scrollbars=yes');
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
  var contr, pardname, oppsnames, ETF, Olead; // RWG indy & ETF
  var section, dir, isHowell, title_pair_id, title, pair_id_nodir, pairnames;
  var i, winwidth, w, d, ix, parenturl, parentjs, js, css;
  var bnum, round, pscore, nscore, pct, cname; // RWG round
  var psum = 0, nboards = 0, npos = 0, nneg = 0;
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

  winwidth = 600;
  
  if (hasContracts) { winwidth += 80; }
  if (hasLeads) { winwidth += 30; }
  if (isindy) { winwidth += 150; } //RWG
  w = window.open('', '', 'width=' + winwidth + ',height=720,scrollbars=yes');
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
  
  /* Generate results for each board */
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
  if (hasLeads) { d.write('<td>Ld<\/td>'); }
  d.write('<td>Opponents<\/td><\/tr><\/thead>\n');
  d.write('<tbody>\n');

  pair_id_nodir = pair_id;
  if (!isHowell)  { pair_id_nodir = pair_id_nodir.substr(0,pair_id_nodir.length-1); }
  if (oneSection) { pair_id_nodir = pair_id_nodir.substr(section.length); }
  
  for (i=0; i < handix.length; i++) {
    bnum = handix[i];
    rs = scoreLookup(b[i], top, pair_id_nodir, dir, hasContracts, hasLeads, isindy); // RWG indy
/* indy==1      rs = [ [bb[i+4], bb[i+5],    bb[i+7],    bb[i+2],    bb[i+3],   bb[i+8], bb[i+9] ]   */
/* assume player=e   [ ew_score,   mp_ew, pard_id(w), opp1_id(n), opp2_id(s), contr+res, ETF,OL  ] RWG indy */
/* indy==0      rs = [ [bb[i],   bb[i+1],    bb[i+2],                           bb[i+6], bb[i+7] ]   */
/* assume pair=ns    [ ns_score,   mp_ns, ew_pair_id,                         contr+res, ETF,OL  ] RG pairs */
    if (rs[0] === -1) { continue; }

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
      if (contr === 'PASS') { d.write('<td>' + 'Pass Out' + '<\/td>'); }
      else if (contr === '') { d.write('<td>' + 'Missing' + '<\/td>'); }
      else {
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
    }
		// ETF
		if (hasContracts) {
			ETF = isindy ? rs[5+hasContracts] : rs[3+hasContracts]; // RWG ETF, rs index is one less than OLead index 
    	d.write('<td class="center">' + ETF + '<\/td>');
		}

		// old Olead = isindy ? rs[5+hasContracts] : rs[3+hasContracts]; // RWG indy - below subbed 'Olead' for 'rs[3+hasContracts]'
		// new Olead after adding ETF
		Olead = isindy ? rs[7+hasContracts] : rs[5+hasContracts]; // RWG indy - below subbed 'Olead' for 'rs[3+hasContracts]'
    if (hasLeads) {
      if (Olead.length === 0) { d.write('<td><\/td>'); }
      else {
        suit = Olead.substr(0,1);
        if (suit === 'S') { suitHTML = '&spades;'; }
        else if (suit === 'H') { suitHTML = '<span class="hs">&hearts;</span>'; }
        else if (suit === 'D') { suitHTML = '<span class="ds">&diams;</span>'; }
        else if (suit === 'C') { suitHTML = '&clubs;'; }
        if (Olead.length === 2) {
          d.write('<td>' + suitHTML + Olead.substr(1,1) + '<\/td>');
        }
        else {
          leadFlag = Olead.substr(2,1);
          if (leadFlag === '=') { leadClass = 'opplead'; }
          else if (leadFlag === '?') { leadClass = 'badlead'; }
          d.write('<td><span class="' + leadClass + '">' + suitHTML +
            Olead.substr(1,1) + '<\/span><\/td>');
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
	if (hasContracts) {
  	d.write('<p><sup>1<\/sup> ETF is the Extra Trick Factor: the number of tricks declarer took greater or fewer than the number computed by Bo Haglund\'s Double Dummy program.\n');
	}
  d.write('<\/body><\/html>');

  d.close();
}


