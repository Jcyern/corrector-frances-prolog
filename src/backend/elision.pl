:- module(elision, [detectar_elision/2, corregir_elision/2]).

:- use_module(tokenizar).
:- use_module(errores).

% detectar_elision(+Texto, -Errores)
% Errores = [error(elision, Pos, Forma, Descripcion)]
% Regla: un clítico (o su prefijo elidido) seguido de una palabra que
% empieza por vocal debe llevar apóstrofo. También "si" ante "il"/"ils".
detectar_elision(Texto, Errores) :-
    tokenizar:tokenizar(Texto, Tokens),
    findall(
        error(elision, Pos, Forma, Descripcion),
        ( error_elision(Tokens, Pos, Forma),
          errores:error_info(elision, Descripcion, _, _, _)
        ),
        Errores).

error_elision(Tokens, Pos, Forma) :-
    append(Antes, [A,B|_Despues], Tokens),
    (   ( clitico_elidible(A), empieza_vocal(B) )
    ;   ( A == si, memberchk(B, [il,ils]) )
    ),
    length(Antes, Pos),
    Forma = A.

% corregir_elision(+Original, -Corregida)
% Fusiona cada par clítico+vocal en una sola palabra con apóstrofo.
corregir_elision(Original, Corregida) :-
    tokenizar:tokenizar(Original, Tokens),
    elidir_tokens(Tokens, Nuevos),
    atomic_list_concat(Nuevos, ' ', Atom),
    atom_string(Atom, Corregida).

elidir_tokens([], []).
elidir_tokens([A,B|Resto], [Nuevo|Out]) :-
    (   ( clitico_elidible(A), empieza_vocal(B) )
    ;   ( A == si, memberchk(B, [il,ils]) )
    ),
    !,
    prefijo_elidido(A, Prefijo),
    atomic_list_concat([Prefijo, '\'', B], Nuevo),
    elidir_tokens(Resto, Out).
elidir_tokens([A|Resto], [A|Out]) :-
    elidir_tokens(Resto, Out).

% --- Conocimiento: clíticos que eliden y su prefijo ---

clitico_elidible(je).
clitico_elidible(me).
clitico_elidible(te).
clitico_elidible(se).
clitico_elidible(le).
clitico_elidible(la).
clitico_elidible(de).
clitico_elidible(ne).
clitico_elidible(que).
clitico_elidible(ce).
clitico_elidible(jusque).
clitico_elidible(lorsque).
clitico_elidible(puisque).
clitico_elidible(quoique).
% Formas ya elididas (les falta el apóstrofo).
clitico_elidible(j).
clitico_elidible(m).
clitico_elidible(t).
clitico_elidible(s).
clitico_elidible(l).
clitico_elidible(d).
clitico_elidible(n).
clitico_elidible(c).
clitico_elidible(qu).
clitico_elidible(jusqu).
clitico_elidible(lorsqu).
clitico_elidible(puisqu).
clitico_elidible(quoiqu).

prefijo_elidido(je, j).
prefijo_elidido(me, m).
prefijo_elidido(te, t).
prefijo_elidido(se, s).
prefijo_elidido(le, l).
prefijo_elidido(la, l).
prefijo_elidido(de, d).
prefijo_elidido(ne, n).
prefijo_elidido(que, qu).
prefijo_elidido(ce, c).
prefijo_elidido(jusque, jusqu).
prefijo_elidido(lorsque, lorsqu).
prefijo_elidido(puisque, puisqu).
prefijo_elidido(quoique, quoiqu).
prefijo_elidido(si, s).
prefijo_elidido(j, j).
prefijo_elidido(m, m).
prefijo_elidido(t, t).
prefijo_elidido(s, s).
prefijo_elidido(l, l).
prefijo_elidido(d, d).
prefijo_elidido(n, n).
prefijo_elidido(c, c).
prefijo_elidido(qu, qu).
prefijo_elidido(jusqu, jusqu).
prefijo_elidido(lorsqu, lorsqu).
prefijo_elidido(puisqu, puisqu).
prefijo_elidido(quoiqu, quoiqu).

empieza_vocal(Token) :-
    atom_chars(Token, [C|_]),
    vocal(C).

vocal(a). vocal(e). vocal(i). vocal(o). vocal(u). vocal(y).
vocal('à'). vocal('â'). vocal('ä').
vocal('é'). vocal('è'). vocal('ê'). vocal('ë').
vocal('î'). vocal('ï').
vocal('ô'). vocal('ö').
vocal('ù'). vocal('û'). vocal('ü').
vocal('œ'). vocal('æ').
