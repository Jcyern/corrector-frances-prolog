:- module(elision,
          [ detectar_elision/2,
            detectar_elision_tokens/2,
            corregir_elision/2
          ]).

:- use_module('../../texto/tokenizar').

% detectar_elision_tokens(+Toks, -Hallazgos)
% Toks son tok/5. Emite hallazgo(elision, TokIni, TokFin, [Nuevo]).
% Regla: un clítico (o su prefijo elidido) seguido de una palabra que
% empieza por vocal debe llevar apóstrofo. También "si" ante "il"/"ils".
detectar_elision_tokens(Toks, Hallazgos) :-
    findall(hallazgo(elision, IA, IB1, [Nuevo]),
        ( append(_, [tok(A, IA, _, _, _), tok(B, IB, _, _, _)|_], Toks),
          (   ( clitico_elidible(A), empieza_vocal(B) )
          ;   ( A == si, memberchk(B, [il, ils]) )
          ),
          IB1 is IB + 1,
          prefijo_elidido(A, Prefijo),
          atomic_list_concat([Prefijo, '\'', B], Nuevo)
        ),
        Hallazgos).

% Compatibilidad: recibe el texto, tokeniza y delega.
detectar_elision(Texto, Hallazgos) :-
    tokenizar:tokenizar_con_pos(Texto, Toks),
    detectar_elision_tokens(Toks, Hallazgos).

% corregir_elision(+Original, -Corregida)
% Conveniencia: aplica solo las elisiones sobre la oración.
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

% Palabras con h muda (se eliden): l'homme, l'heure, l'hôpital...
% Las h aspiradas (le hibou, le héros, le hasard...) no están aquí a propósito:
% ante una h desconocida no se elide, para no generar falsos positivos.
h_muda(homme).      h_muda(hommes).
h_muda(heure).      h_muda(heures).
h_muda(hôpital).    h_muda(hôpitaux).
h_muda(hôtel).      h_muda(hôtels).
h_muda(hiver).
h_muda(herbe).      h_muda(herbes).
h_muda(habitude).   h_muda(habitudes).
h_muda(huile).      h_muda(huiles).
h_muda(honneur).    h_muda(honneurs).
h_muda(humanité).
h_muda(histoire).   h_muda(histoires).
h_muda(heureux).    h_muda(heureuse).  h_muda(heureuses).
h_muda(habiter).    h_muda(habite).    h_muda(habites).  h_muda(habitent).
h_muda(hésiter).    h_muda(hésite).    h_muda(hésites).  h_muda(hésitent).

% Vocal inicial. La "y" es vocal cuando suena como tal ("y", "il y a") pero
% consonántica ante vocal ("yacht", "yole", "yeux", "yoga").
empieza_vocal(Token) :-
    atom_chars(Token, [C|Resto]),
    (   C == h
    ->  h_muda(Token)
    ;   vocal(C),
        (   C == y
        ->  y_vocal(Resto)
        ;   true
        )
    ).

y_vocal([]).
y_vocal([C|_]) :- \+ vocal(C).

vocal(a). vocal(e). vocal(i). vocal(o). vocal(u). vocal(y).
vocal('à'). vocal('â'). vocal('ä').
vocal('é'). vocal('è'). vocal('ê'). vocal('ë').
vocal('î'). vocal('ï').
vocal('ô'). vocal('ö').
vocal('ù'). vocal('û'). vocal('ü').
vocal('œ'). vocal('æ').
