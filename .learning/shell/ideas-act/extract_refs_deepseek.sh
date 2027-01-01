
#: Simple ver, made in chat.deepseek.com;
#: Using for trans refs' div-html-code on chat.deepseek.com
#:  into markdown refs syntax.
extract_refs () 
(
	PREFIX="${PREFIX:-}" SEP="${SEP:--}" perl -0777 -ne '
		my @refs = map { s/&amp;/&/gr } /<a\b[^>]*?\bhref="([^"]+)"/g;
		
		#: with: -MList::Util=pairs -Mfeature=say
		#: also can:
		#; :	say join "\n", map {
		#; :		my $l = length($ENV{PREFIX} // "") 
		#; :			? join("", $ENV{PREFIX}, $ENV{SEP} // "-", $_->[0] + 1) 
		#; :			: $_->[0] + 1 ;
		#; :		sprintf "[^%s]: %s", $l, $_->[1]
		#; :	} pairs @refs ;
		#: but mem will be O(n) not O(1).
		
		print map {
			my $label = length($ENV{PREFIX} // "")
				? join("", $ENV{PREFIX}, $ENV{SEP} // "-", $_ + 1)
				: $_ + 1 ;
			sprintf "[^%s]: %s\n", $label, $refs[$_] ;
		} 0 .. $#refs ;
	' "$@" && 
	: )
