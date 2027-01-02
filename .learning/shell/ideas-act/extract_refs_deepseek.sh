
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
	: ) && 
:



##  a complex ver which having opt supported

extract_refs () 
#'	extract_refs: turn HTML files into markdown footnote lines.
#'	usage: extract_refs [-p name] [-s sep] <file...>
#'	e.g.:  extract_refs tmp.html            ->  [^1]: https://...
#'	       extract_refs tmp.html -p 1 -s -  ->  [^1-1]: https://...
#'	       extract_refs tmp.html -p x -s .  ->  [^x.1]: https://...
(
	#'	style: convert a name to a given style.
	#'	usage: style <style> <text>
	#'	e.g.:  style upper_under "prefix separator"  ->  PREFIX_SEPARATOR
	style () 
	(
		{ style_name=${1} && { shift 1 ; } ; } && 
		{ text=${1} && { shift 1 ; } ; } && 
		
		case "$style_name" 
		in 
			(upper_under) printf '%s' "$text" | tr ' ' '_' | tr 'a-z' 'A-Z' && : ;;
			(lower_under) printf '%s' "$text" | tr ' ' '_' | tr 'A-Z' 'a-z' && : ;;
			(long_opt) printf '%s' "$text" | tr ' ' '-' | sed 's/^/--/' && : ;;
			(upper_single) printf '%s' "$text" | tr -d ' ' | tr 'a-z' 'A-Z' && : ;;
			(lower_single) printf '%s' "$text" | tr -d ' ' | tr 'A-Z' 'a-z' && : ;;
			(*) printf 'style: unknown style: %s\n' "$style_name" >&2 && return 2 ;;
		esac && 
		: ) && 
	
	#'	spec: print the option table, or one line matching a name.
	#'	usage: spec                            -> all lines
	#'	e.g.:  spec prefix                     -> "p, prefix"
	#'	       spec --prefix-separator         -> "s, prefix separator"
	spec () 
	(
		{ query=${1:-} && { shift 1 ; :; } ; } && 
		
		raw=$(
			echo 's, prefix separator' &&
			echo 'p, prefix'           &&
			: ) &&
		if test -z "$query" ;
		then 
			printf '%s\n' "$raw" && 
			return 0;
			:;
		else 
			q_norm=$(printf '%s' "$query" | sed 's/^-*//' | tr '-' '_' | tr ' ' '_' | tr 'A-Z' 'a-z') && 
			
			_cnt=$(( 0 )) && 
			0< <(printf '%s\n' "$raw") while IFS=, read -r -- short long ;
			do 
				short=${short# } && 
				long=${long# } && 
				
				l_norm=$(printf '%s' "$long" | tr ' ' '_') && 
				if test "$q_norm" = "$short" || test "$q_norm" = "$l_norm" ;
				then 
					printf '%s, %s\n' "$short" "$long" && 
					_cnt=$(( _cnt + 1 )) && 
					:;
				else 
					:;
				fi && 
				:; 
			done && 
			{ ! ( exit "$_cnt" ) ; return $? ; }
			:;
		fi &&
		: ) && 
	
	#'	gen: generate shell code for the parser.
	#'	stdin: spec lines ("short, long name").
	#'	usage:
	#'	  spec | gen init                        -> p="" && p_set=$(( 0 )) && ...
	#'	  spec | gen expect_case expect          -> case "$expect" in ... esac
	#'	  spec | gen opt_case expect             -> case "$arg" in ... esac
	#'	  spec | gen finalize_if shell_quote     -> if p_set > 0 ; then printf "P=%s;" ...; fi && ...
	#'	  spec prefix | gen env_default ''       -> "${P:-${PREFIX:-}}"
	#'	  spec s | gen env_default -             -> "${S:-${PREFIX_SEPARATOR:--}}"
	gen () 
	(
		{ mode=${1} && { shift 1 ; } ; } && 
		
		case "$mode" 
		in 
			(init) 
				echo '
					'"$(
						while IFS=, read -r -- short long ;
						do 
							long=${long# } && 
							s_var=$(style lower_single "$short") && 
							l_var=$(style lower_under "$long") && 
							echo '
								'"${s_var}"'="" && 
								'"${s_var}_set"'=$(( 0 )) && 
								'"${l_var}"'="" && 
								'"${l_var}_set"'=$(( 0 )) && ' && 
							:; 
						done && 
						: )"'
					: ' && 
				: ;;
			(expect_case) 
				{ expect_var=${1} && { shift 1 ; } ; } && 
				
				echo '
					case "$'"${expect_var}"'" 
					in '"$(
						while IFS=, read -r -- short long ;
						do 
							long=${long# } && 
							s_var=$(style lower_single "$short") && 
							l_var=$(style lower_under "$long") && 
							echo '
								('"${s_var}"') '"${s_var}"'=\$arg && '"${s_var}_set"'=1 && : ;;
								('"${l_var}"') '"${l_var}"'=\$arg && '"${l_var}_set"'=1 && : ;;' && 
							:; 
						done && 
						: )"'
					esac && 
					: ' && 
				: ;;
			(opt_case) 
				{ expect_var=${1} && { shift 1 ; } ; } && 
				
				echo '
					case "$arg" 
					in '"$(
						while IFS=, read -r -- short long ;
						do 
							long=${long# } && 
							s_var=$(style lower_single "$short") && 
							l_var=$(style lower_under "$long") && 
							l_opt=$(style long_opt "$long") && 
							echo 	'' && 
							echo 	'(-'"${s_var}"') '"${expect_var}"'='"${s_var}"' && continue; : ;;' && 
							echo 	'(-'"${s_var}"'=*) '"${s_var}"'=\${arg#*=} && '"${s_var}_set"'=1 && continue; : ;;' && 
							echo 	'('"${l_opt}"') '"${expect_var}"'='"${l_var}"' && continue; : ;;' && 
							echo 	'('"${l_opt}"'=*) '"${l_var}"'=\${arg#*=} && '"${l_var}_set"'=1 && continue; : ;;' && 
							:; 
						done && 
						: )"'
						
						(--) 
							opts_done=$(( opts_done + 1 )) && 
							continue;
							: ;;
						(-*) 
							printf 'extract_refs: unknown option: %s\n' "$arg" >&2 && 
							return 2;
							: ;;
						(*) 
							params="$params $(shell_quote "$arg")" && 
							continue;
							: ;;
					esac && 
					: ' && 
				: ;;
			(finalize_if) 
				{ quote_fn=${1} && { shift 1 ; } ; } && 
				
				echo '
					'"$(
						while IFS=, read -r -- short long ;
						do 
							long=${long# } && 
							s_var=$(style lower_single "$short") && 
							l_var=$(style lower_under "$long") && 
							s_upper=$(style upper_single "$short") && 
							l_upper=$(style upper_under "$long") && 
							echo '
								if { ! ( exit $(( '"${s_var}_set"' > 0 )) ) ; } ; then printf '"'${s_upper}=%s;'"' "$('"${quote_fn}"' "$'"${s_var}"'")"; fi && 
								if { ! ( exit $(( '"${l_var}_set"' > 0 )) ) ; } ; then printf '"'${l_upper}=%s;'"' "$('"${quote_fn}"' "$'"${l_var}"'")"; fi && 
								: ' && 
							:; 
						done && 
						: )"'
					: ' && 
				: ;;
			(env_default) 
				{ default=${1:-} && { shift 1 ; :; } ; } && 
				
				while IFS=, read -r -- short long ;
				do 
					long=${long# } && 
					s_upper=$(style upper_single "$short") && 
					l_upper=$(style upper_under "$long") && 
					printf '"${%s:-${%s:-%s}}"' "$s_upper" "$l_upper" "$default" && 
					:; 
				done && 
				: ;;
			(*) 
				printf 'gen: unknown mode: %s\n' "$mode" >&2 && 
				return 2 ;;
		esac && 
		: ) && 
	
	#'	eval_param: expand one option's env default expression.
	#'	usage: eval_param <name> [default]
	#'	e.g.:  eval_param prefix ''  ->  P or PREFIX or ""
	#'	       eval_param s -        ->  S or PREFIX_SEPARATOR or "-"
	eval_param () 
	(
		{ query=${1}      && { shift 1 ; } ; } && 
		{ default=${1:-}  && { shift 1 ; :; } ; } && 
		
		expr=$(spec "${query}" | gen env_default "${default}") && 
		eval 'echo "'"${expr}"'"' && 
		: ) && 
	
	#'	shell_quote: quote a string so it survives eval.
	#'	usage: shell_quote <string>
	#'	e.g.:  shell_quote "a'b"  ->  'a'\''b'
	shell_quote () 
	(
		{ text=${1} && { shift 1 ; } ; } && 
		
		printf '%s' "'$(printf '%s' "$text" | sed "s/'/'\\\\''/g")'" && 
		: ) && 
	
	#'	transform: turn argv into shell code (assignments + set --).
	#'	usage: transform <argv...>
	#'	stdout: P='x';set -- 'file1' 'file2'
	transform () 
	(
		eval "$(spec | gen init)" && 
		params="" && 
		expect="" && 
		opts_done=$(( 0 )) && 
		while test $# -gt 0 ;
		do 
			arg=$1 && 
			shift && 
			if test -n "$expect" ;
			then 
				eval "$(spec | gen expect_case expect)" && 
				expect="" && 
				continue;
				:; 
			fi && 
			if { ! ( exit $(( opts_done > 0 )) ) ; } ;
			then 
				params="$params $(shell_quote "$arg")" && 
				continue;
				:; 
			fi && 
			eval "$(spec | gen opt_case expect)" && 
			:; 
		done && 
		if test -n "$expect" ;
		then 
			printf 'extract_refs: missing argument for %s\n' "$expect" >&2 && 
			return 2;
			:;
		fi && 
		eval "$(spec | gen finalize_if shell_quote)" && 
		printf 'set --%s\n' "$params" && 
		: ) && 
	
	#'	__main__: run perl with PREFIX and SEP from parsed options.
	#'	usage: __main__ <file...>
	#'	e.g.:  __main__ tmp  ->  [^1]: url1 ...
	__main__ () 
	(
		PREFIX=$(eval_param prefix '') SEP=$(eval_param s -) perl -0777 -ne '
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
					: $_ + 1;
				sprintf "[^%s]: %s\n", $label, $refs[$_];
			} 0 .. $#refs;
		' "$@" && 
		: ) && 
	
	code=$(transform "$@") && 
	eval "$code" && 
	__main__ "$@" && 
	: ) && 
:


